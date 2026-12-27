//! Profiles on an account (self and family) with their conditions, medicines and lab history. Loading an account's
//! profiles is five queries in total (profiles, then conditions / medicines / labs / fasts for all of them with IN), never one per
//! profile. Every write checks the profile belongs to the account.
use crate::app::enums::{Activity, Allergen, Budget, DayPart, FoodTiming, Gender, Kinship, LabKind, Madhab, NightRule, Pregnancy};
use crate::app::exceptions::AppError;
use crate::app::models::{lab_result, profile, profile_condition, profile_fast, profile_medicine, user};
use sea_orm::ActiveValue::{NotSet, Set};
use sea_orm::{ActiveModelTrait, ActiveValue, ColumnTrait, DatabaseConnection, DatabaseTransaction, EntityTrait, PaginatorTrait, QueryFilter, QueryOrder, QuerySelect, TransactionTrait};
use serde_json::{json, Value};

pub struct ProfileRepository {
    pub(super) db: DatabaseConnection,
}

/// A profile with everything hanging off it.
#[derive(Debug, Clone)]
pub struct FullProfile {
    pub profile: profile::Model,
    pub conditions: Vec<profile_condition::Model>,
    pub medicines: Vec<profile_medicine::Model>,
    pub labs: Vec<lab_result::Model>,
    /// slugs of the voluntary fasts they keep
    pub fasts: Vec<String>,
}

/// What a profile form saves (validated by the service before it gets here).
#[derive(Debug, Clone)]
pub struct ProfileFields {
    pub name: String,
    pub relation: Kinship,
    pub birth_year: Option<i16>,
    pub gender: Gender,
    pub country: String,
    pub pregnancy: Pregnancy,
    pub mode: String,
    pub allergies: Vec<String>,
    pub surgeries: Vec<String>,
    /// (condition id, year diagnosed)
    pub conditions: Vec<(i32, Option<i16>)>,
    pub height_cm: Option<i16>,
    pub waist_cm: Option<i16>,
    pub activity: Option<Activity>,
    pub sleep_hours: Option<f32>,
    pub budget: Option<Budget>,
    pub allergens: Vec<Allergen>,
    pub place: Option<String>,
}

/// Where and what a person fasts.
#[derive(Debug, Clone)]
pub struct FastingFields {
    pub place: Option<String>,
    /// None = as the country does
    pub method: Option<String>,
    pub night: Option<NightRule>,
    pub madhab: Option<Madhab>,
    pub fasts: Vec<String>,
}

#[derive(Debug, Clone)]
pub struct MedicineFields {
    pub medicine_id: Option<i32>,
    pub generic_id: Option<i32>,
    pub custom_name: String,
    pub dose_text: String,
    pub times: Vec<DayPart>,
    pub food_timing: FoodTiming,
    pub started_on: Option<String>,
    pub note: String,
}

/// Whether a saved person now lives somewhere else; a new person has not moved.
fn has_moved(before: &ActiveValue<Option<String>>, after: Option<&String>) -> bool {
    before.try_as_ref().is_some_and(|before| before.as_ref() != after)
}

impl ProfileRepository {
    pub fn new(db: DatabaseConnection) -> Self {
        Self { db }
    }

    /// All of an account's profiles, fully loaded, in five queries.
    pub async fn all(&self, user_id: i32) -> Result<Vec<FullProfile>, AppError> {
        let profiles = profile::Entity::find().filter(profile::Column::UserId.eq(user_id)).order_by_asc(profile::Column::Sort).order_by_asc(profile::Column::Id).all(&self.db).await?;
        if profiles.is_empty() {
            return Ok(Vec::new());
        }
        let ids: Vec<i32> = profiles.iter().map(|item| item.id).collect();
        let (conditions, medicines, labs, fasts) = tokio::try_join!(
            profile_condition::Entity::find().filter(profile_condition::Column::ProfileId.is_in(ids.clone())).all(&self.db),
            profile_medicine::Entity::find().filter(profile_medicine::Column::ProfileId.is_in(ids.clone())).order_by_asc(profile_medicine::Column::Id).all(&self.db),
            lab_result::Entity::find().filter(lab_result::Column::ProfileId.is_in(ids.clone())).order_by_asc(lab_result::Column::TakenOn).all(&self.db),
            profile_fast::Entity::find().filter(profile_fast::Column::ProfileId.is_in(ids)).all(&self.db),
        )?;
        Ok(profiles
            .into_iter()
            .map(|item| FullProfile {
                conditions: conditions.iter().filter(|row| row.profile_id == item.id).cloned().collect(),
                medicines: medicines.iter().filter(|row| row.profile_id == item.id).cloned().collect(),
                labs: labs.iter().filter(|row| row.profile_id == item.id).cloned().collect(),
                fasts: fasts.iter().filter(|row| row.profile_id == item.id).map(|row| row.fast_slug.clone()).collect(),
                profile: item,
            })
            .collect())
    }

    pub async fn one(&self, user_id: i32, profile_id: i32) -> Result<FullProfile, AppError> {
        self.all(user_id).await?.into_iter().find(|item| item.profile.id == profile_id).ok_or(AppError::NotFound("profile"))
    }

    pub(super) async fn owned(&self, user_id: i32, profile_id: i32) -> Result<profile::Model, AppError> {
        profile::Entity::find_by_id(profile_id).filter(profile::Column::UserId.eq(user_id)).one(&self.db).await?.ok_or(AppError::NotFound("profile"))
    }

    fn texts(items: &[String]) -> Value {
        json!(items.iter().map(|text| text.trim()).filter(|text| !text.is_empty()).map(|text| text.chars().take(120).collect::<String>()).take(30).collect::<Vec<_>>())
    }

    /// A new profile, if the account holds fewer than `most`. The account's row is locked while they are counted: many sendings at one moment
    /// cannot pass the limit together.
    pub async fn create(&self, user_id: i32, most: Option<u64>, fields: &ProfileFields) -> Result<i32, AppError> {
        let transaction = self.db.begin().await?;
        if let Some(most) = most {
            user::Entity::find_by_id(user_id).lock_exclusive().one(&transaction).await?;
            if profile::Entity::find().filter(profile::Column::UserId.eq(user_id)).count(&transaction).await? >= most {
                return Err(AppError::Upgrade("profiles"));
            }
        }
        Self::save(transaction, user_id, None, fields).await
    }

    pub async fn update(&self, user_id: i32, profile_id: i32, fields: &ProfileFields) -> Result<i32, AppError> {
        Self::save(self.db.begin().await?, user_id, Some(profile_id), fields).await
    }

    /// Writes the profile and replaces its conditions.
    async fn save(transaction: DatabaseTransaction, user_id: i32, profile_id: Option<i32>, fields: &ProfileFields) -> Result<i32, AppError> {
        let mut model = match profile_id {
            Some(id) => {
                let found = profile::Entity::find_by_id(id).filter(profile::Column::UserId.eq(user_id)).one(&transaction).await?.ok_or(AppError::NotFound("profile"))?;
                let is_same = found.pregnancy == fields.pregnancy;
                let mut model: profile::ActiveModel = found.into();
                // what they asked their doctor was about the earlier state
                if !is_same {
                    model.treat_asked = Set(false);
                }
                model
            }
            None => profile::ActiveModel { id: NotSet, user_id: Set(user_id), sort: Set(0), ..Default::default() },
        };
        model.name = Set(fields.name.trim().chars().take(80).collect());
        model.relation = Set(fields.relation);
        model.birth_year = Set(fields.birth_year);
        model.gender = Set(fields.gender);
        model.country = Set(fields.country.clone());
        model.pregnancy = Set(fields.pregnancy);
        model.mode = Set(fields.mode.clone());
        model.allergies = Set(Self::texts(&fields.allergies));
        model.surgeries = Set(Self::texts(&fields.surgeries));
        model.height_cm = Set(fields.height_cm);
        model.waist_cm = Set(fields.waist_cm);
        model.activity = Set(fields.activity);
        model.sleep_hours = Set(fields.sleep_hours);
        model.budget = Set(fields.budget);
        let mut kinds = fields.allergens.clone();
        kinds.dedup();
        model.allergens = Set(json!(kinds));
        // a method chosen for one place does not follow somebody to another
        if has_moved(&model.place, fields.place.as_ref()) {
            model.time_method = Set(None);
        }
        model.place = Set(fields.place.clone());
        let saved = model.save(&transaction).await?;
        let id = match saved.id {
            sea_orm::ActiveValue::Set(id) | sea_orm::ActiveValue::Unchanged(id) => id,
            sea_orm::ActiveValue::NotSet => return Err(AppError::Internal("profile id missing".to_owned())),
        };
        profile_condition::Entity::delete_many().filter(profile_condition::Column::ProfileId.eq(id)).exec(&transaction).await?;
        if !fields.conditions.is_empty() {
            let rows = fields.conditions.iter().map(|(condition_id, year)| profile_condition::ActiveModel { profile_id: Set(id), condition_id: Set(*condition_id), diagnosed_year: Set(*year) });
            profile_condition::Entity::insert_many(rows).exec(&transaction).await?;
        }
        transaction.commit().await?;
        Ok(id)
    }

    /// Where a person fasts, their school of law and the voluntary fasts they keep.
    pub async fn save_fasting(&self, user_id: i32, profile_id: i32, fields: FastingFields) -> Result<(), AppError> {
        let transaction = self.db.begin().await?;
        let found = profile::Entity::find_by_id(profile_id).filter(profile::Column::UserId.eq(user_id)).one(&transaction).await?.ok_or(AppError::NotFound("profile"))?;
        let mut model: profile::ActiveModel = found.into();
        model.place = Set(fields.place);
        model.time_method = Set(fields.method);
        model.night_rule = Set(fields.night);
        model.madhab = Set(fields.madhab);
        model.update(&transaction).await?;
        profile_fast::Entity::delete_many().filter(profile_fast::Column::ProfileId.eq(profile_id)).exec(&transaction).await?;
        if !fields.fasts.is_empty() {
            let rows = fields.fasts.iter().map(|slug| profile_fast::ActiveModel { profile_id: Set(profile_id), fast_slug: Set(slug.clone()) });
            profile_fast::Entity::insert_many(rows).exec_without_returning(&transaction).await?;
        }
        transaction.commit().await?;
        Ok(())
    }

    pub async fn delete(&self, user_id: i32, profile_id: i32) -> Result<(), AppError> {
        let found = self.owned(user_id, profile_id).await?;
        profile::Entity::delete_by_id(found.id).exec(&self.db).await?;
        Ok(())
    }

    pub async fn add_lab(&self, user_id: i32, profile_id: i32, kind: LabKind, value: f64, taken_on: String, note: String) -> Result<i32, AppError> {
        self.owned(user_id, profile_id).await?;
        let saved = lab_result::ActiveModel { id: NotSet, profile_id: Set(profile_id), kind: Set(kind), value: Set(value), taken_on: Set(taken_on), note: Set(note.chars().take(200).collect()) }.insert(&self.db).await?;
        Ok(saved.id)
    }

    pub async fn delete_lab(&self, user_id: i32, profile_id: i32, lab_id: i32) -> Result<(), AppError> {
        self.owned(user_id, profile_id).await?;
        lab_result::Entity::delete_many().filter(lab_result::Column::Id.eq(lab_id)).filter(lab_result::Column::ProfileId.eq(profile_id)).exec(&self.db).await?;
        Ok(())
    }

    pub async fn add_medicine(&self, user_id: i32, profile_id: i32, fields: &MedicineFields) -> Result<i32, AppError> {
        let mut person: profile::ActiveModel = self.owned(user_id, profile_id).await?.into();
        // a new medicine may be one to ask a doctor about before a treat day
        person.treat_asked = Set(false);
        person.update(&self.db).await?;
        let saved = profile_medicine::ActiveModel {
            id: NotSet,
            profile_id: Set(profile_id),
            medicine_id: Set(fields.medicine_id),
            generic_id: Set(fields.generic_id),
            custom_name: Set(fields.custom_name.chars().take(120).collect()),
            dose_text: Set(fields.dose_text.chars().take(120).collect()),
            times: Set(json!(fields.times)),
            food_timing: Set(fields.food_timing),
            started_on: Set(fields.started_on.clone()),
            stopped_on: Set(None),
            note: Set(fields.note.chars().take(200).collect()),
        }
        .insert(&self.db)
        .await?;
        Ok(saved.id)
    }

    /// Stop (keeps it in history with a date) or remove a medicine.
    pub async fn stop_medicine(&self, user_id: i32, profile_id: i32, row_id: i32, stopped_on: Option<String>) -> Result<(), AppError> {
        self.owned(user_id, profile_id).await?;
        let found = profile_medicine::Entity::find_by_id(row_id).filter(profile_medicine::Column::ProfileId.eq(profile_id)).one(&self.db).await?.ok_or(AppError::NotFound("medicine"))?;
        match stopped_on {
            Some(date) => {
                let mut model: profile_medicine::ActiveModel = found.into();
                model.stopped_on = Set(Some(date));
                model.update(&self.db).await?;
            }
            None => {
                profile_medicine::Entity::delete_by_id(found.id).exec(&self.db).await?;
            }
        }
        Ok(())
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn only_a_saved_person_can_move() {
        let (dhaka, london) = ("dhaka".to_owned(), "gb-london".to_owned());
        assert!(!has_moved(&ActiveValue::NotSet, Some(&london)));
        assert!(!has_moved(&ActiveValue::Unchanged(Some(dhaka.clone())), Some(&dhaka)));
        assert!(has_moved(&ActiveValue::Unchanged(Some(dhaka.clone())), Some(&london)));
        assert!(has_moved(&ActiveValue::Unchanged(Some(dhaka)), None));
    }
}
