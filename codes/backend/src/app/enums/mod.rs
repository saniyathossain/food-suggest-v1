//! One definition per closed list. Domain enums map to DB text columns; driver enums map to env values.
mod app;
mod domain;
mod drivers;
mod sync;

pub use domain::{DayPart, IdeaReason, Measure, TreatMeal, Activity, AgeGroup, Allergen, Band, Budget, CautionBasis, Criterion, DetailKind, Division, FastKind, FastMoment, FastStance, Madhab, NightRule, WhyBasis, PaymentDriver, PaymentStatus, FeatureKey, FoodTiming, LabKind, MedicineForm, Kinship, MealTime, MeterKey, MeterKind, Pregnancy, Role, Severity, CookingFat, CookingMethod, DietModeKind, Difficulty, DishKind, MenuPart, RecipeKind, FoodOrigin, GlycemicBand, ModeNoteKind, ModeStance, ModeTipKind, SeasonStatus, Gender, LinkKind, LinkOrigin, LinkVerdict, Locale, MediaStatus, PairKind, TimingKind, Verdict};
pub use app::{AppEventKind, AppGrade, AppPlatform, AppScreen, ClientKind, RootedPolicy};
pub use drivers::{AnalyticsDriver, AppEnv, CacheDriver, LogChannel, LogFormat, MailDriver, MailEncryption, StorageDriver};
pub use sync::{SyncKind, SyncMethod, SyncMode, SyncStatus};
