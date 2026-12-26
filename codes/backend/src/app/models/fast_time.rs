use sea_orm::entity::prelude::*;

/// The published times of one calendar day in one district ("HH:MM", local 24-hour clock).
#[derive(Clone, Debug, PartialEq, Eq, DeriveEntityModel)]
#[sea_orm(table_name = "fast_times")]
pub struct Model {
    #[sea_orm(primary_key, auto_increment = false)]
    pub district_code: String,
    /// ISO date
    #[sea_orm(primary_key, auto_increment = false)]
    pub day: String,
    pub sehri_ends: String,
    pub fajr: String,
    pub iftar: String,
}

#[derive(Copy, Clone, Debug, EnumIter, DeriveRelation)]
pub enum Relation {}

impl ActiveModelBehavior for ActiveModel {}
