//! Writes for a diet mode: on or off and its place, and the medical review of its notes: a reviewed note becomes visible, with who reviewed it and when.
use super::CatalogRepository;
use crate::app::dtos::mode::DietModePatchDto;
use crate::app::enums::ModeNoteKind;
use crate::app::exceptions::AppError;
use crate::app::models::{diet_mode, diet_mode_caution, diet_mode_condition};
use sea_orm::ActiveValue::Set;
use sea_orm::{ActiveModelTrait, ColumnTrait, EntityTrait, QueryFilter};

impl CatalogRepository {
    /// Switch a diet mode on or off, or move it. Returns its id; the cached snapshot is dropped.
    pub async fn update_mode(&self, slug: &str, input: &DietModePatchDto) -> Result<i32, AppError> {
        let found = diet_mode::Entity::find().filter(diet_mode::Column::Slug.eq(slug)).one(&self.db).await?;
        let mut active: diet_mode::ActiveModel = found.ok_or(AppError::NotFound("diet mode"))?.into();
        if let Some(on) = input.active {
            active.active = Set(on);
        }
        if let Some(sort) = input.sort {
            active.sort = Set(sort);
        }
        let saved = active.update(&self.db).await?;
        self.flush().await;
        Ok(saved.id)
    }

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
