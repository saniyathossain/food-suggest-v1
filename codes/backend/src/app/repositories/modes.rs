//! Medical review of a diet mode's notes: a reviewed note becomes visible, with who reviewed it and when.
use super::CatalogRepository;
use crate::app::enums::ModeNoteKind;
use crate::app::exceptions::AppError;
use crate::app::models::{diet_mode_caution, diet_mode_condition};
use sea_orm::ActiveValue::Set;
use sea_orm::{ActiveModelTrait, EntityTrait};

impl CatalogRepository {
    pub async fn review_mode_note(&self, kind: ModeNoteKind, id: i32, reviewer: i32, on: &str) -> Result<(), AppError> {
        match kind {
            ModeNoteKind::Condition => {
                let found = diet_mode_condition::Entity::find_by_id(id).one(&self.db).await?.ok_or(AppError::NotFound("note"))?;
                let mut note: diet_mode_condition::ActiveModel = found.into();
                note.active = Set(true);
                note.reviewed_by = Set(Some(reviewer));
                note.reviewed_on = Set(Some(on.to_owned()));
                note.update(&self.db).await?;
            }
            ModeNoteKind::Caution => {
                let found = diet_mode_caution::Entity::find_by_id(id).one(&self.db).await?.ok_or(AppError::NotFound("note"))?;
                let mut note: diet_mode_caution::ActiveModel = found.into();
                note.active = Set(true);
                note.reviewed_by = Set(Some(reviewer));
                note.reviewed_on = Set(Some(on.to_owned()));
                note.update(&self.db).await?;
            }
        }
        self.flush().await;
        Ok(())
    }
}
