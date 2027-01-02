//! The parts of a field's `TableRelation` in the IR: its arms, their conditions and where() clauses, and what set it.
//!
//! Which reader takes which arms: the `relation_` fields of [`crate::Field`]. Entry point: `RelationArm`.
use crate::Const;
use serde::{Deserialize, Serialize};

/// What set a field's `TableRelation`: its declaration (also when nothing did), or the `modify(..)` block of one table
/// extension, or those of two or more.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize, Default)]
pub enum RelationSetBy {
    #[default]
    Declaration,
    OneModify,
    SeveralModifies,
}

/// One arm of a `TableRelation`: `if (Kind = const(A)) Table.Field where(...)`.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct RelationArm {
    /// The arm applies when every condition holds (none: always, as the else arm does).
    pub conditions: Vec<RelationCond>,
    /// Object index of the related table; `None` when the workspace does not declare it.
    pub table: Option<usize>,
    /// The related table as written.
    pub table_name: String,
    /// Position of the related field in the related table; `None`: the first primary key field.
    pub field: Option<usize>,
    /// Which related rows are valid; `None` when a where() clause is there but not understood.
    pub wheres: Option<Vec<RelationWhere>>,
    /// The unprobed assumptions the arm rests on; the VM marks them when a value is validated against it.
    #[serde(default)]
    pub assumes: Vec<al_builtins::assumptions::Assumption>,
}

/// An arm of a relation as the Table Relations Metadata table lists it (see [`crate::Field::relation_meta`]).
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct MetaRelationArm {
    /// Positions of the own fields the arm's conditions name.
    pub conditions: Vec<usize>,
    /// Parallel to `conditions`: the condition is `Field = filter(...)`, not `const(...)`.
    #[serde(default)]
    pub filters: Vec<bool>,
    /// Parallel to `conditions`: the Condition Value text the table lists, when it is known: the
    /// ordinal of a `const` option member, the ordinals of a `filter(A | B)` joined by `|`.
    #[serde(default)]
    pub values: Vec<Option<String>>,
    /// Parallel to `conditions`: for `const(" ")` on an Option with a blank member, that member's position. Lowering leaves a blank
    /// member that is not the first one without a relation arm (al-sema `blank_const_member`).
    #[serde(default)]
    pub blank_member: Vec<Option<usize>>,
    /// Object index of the related table.
    pub table: usize,
    /// Position of the related field; `None`: the first primary key field.
    pub field: Option<usize>,
}

/// `Field = const(x)` on the referencing table: `field` is a position in its own field list.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct RelationCond {
    pub field: usize,
    /// The constant of `Field = const(x)`; for a `filter` condition the filter text as written.
    pub value: Const,
    /// `Field = filter(text)`: the arm applies when the field's value passes the filter `value` holds.
    #[serde(default)]
    pub filter: bool,
    /// The unprobed assumption `value` rests on; the VM marks it each time it evaluates the condition.
    #[serde(default)]
    pub assumes: Option<al_builtins::assumptions::Assumption>,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub enum RelationWhere {
    /// `related = const(text)` / `filter(text)` (`filter`): `text` is a filter on the related field.
    Value {
        related: usize,
        text: String,
        #[serde(default)]
        filter: bool,
        /// The one value `Validate` takes the condition as, where `text` read as a filter may differ from it: a quoted
        /// `const(...)`, or an Option's `filter("member")`.
        #[serde(default)]
        literal: Option<String>,
    },
    /// `related = field(own)`: the related field equals the referencing row's field.
    Field { related: usize, own: usize },
}
