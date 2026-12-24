//! Lowering of table schemas: relations, field triggers, CalcFormulas.
//!
//! Entry points: `table_schema`, `relation_arms`, `lower_calc`.
use super::*;

impl Lowerer<'_> {
    pub(crate) fn field_pos(&self, table: usize, id: u32) -> Option<usize> {
        self.members[table].fields.iter().position(|f| f.id == id)
    }

    /// The arms of a field's `TableRelation`, with names resolved from the declaring file's scope.
    pub(crate) fn relation_arms(
        &self,
        oi: usize,
        f: &crate::members::FieldInfo,
        with_filters: bool,
    ) -> Vec<ir::RelationArm> {
        let texts: Vec<(&str, Option<usize>)> = f.relation_texts().collect();
        if texts.len() > 1 {
            return self.joined_relation_arms(oi, with_filters, &texts);
        }
        let Some(&(text, scope)) = texts.first() else {
            return Vec::new();
        };
        self.relation_arms_of(oi, with_filters, text, scope)
    }

    /// The arms of a field whose relation a table extension's `modify` extended: the base's arms, then the extension's
    /// (corpus:"Test TableExt Field Relation"/TableExt_ModifyTableRelation_Unconditional_ValidateUsesWhichTable, corpus:"Test TableExt Field Relation"/TableExt_ModifyTableRelation_Conditional_ValidatePerCondition). Pinned when every relation is one unconditional arm
    /// (the first decides, corpus:"Test TableExt Field Relation"/TableExt_ModifyTableRelation_Unconditional_ValidateUsesWhichTable) or every arm has a condition (corpus:"Test TableExt Field Relation"/TableExt_ModifyTableRelation_Conditional_ValidatePerCondition). Any other combination is not understood
    /// (no arms), so validating the field is refused.
    fn joined_relation_arms(
        &self,
        oi: usize,
        with_filters: bool,
        texts: &[(&str, Option<usize>)],
    ) -> Vec<ir::RelationArm> {
        let parts: Vec<Vec<ir::RelationArm>> = texts
            .iter()
            .map(|&(t, scope)| self.relation_arms_of(oi, with_filters, t, scope))
            .collect();
        if parts.iter().any(Vec::is_empty) {
            return Vec::new();
        }
        let all_unconditional = parts.iter().all(|p| p.len() == 1 && p[0].conditions.is_empty());
        let all_conditional = parts.iter().flatten().all(|a| !a.conditions.is_empty());
        if !all_unconditional && !all_conditional {
            return Vec::new();
        }
        parts.into_iter().flatten().collect()
    }

    /// The table numbers of an arm condition `const(Database::"X")` or `filter(Database::A | Database::B)` on an Integer field,
    /// joined by `|` (al-runner issue 7365; corpus:"REC IfDb Tests": an own table and one of another app,
    /// an if / else if chain, a plain else, the table form without a field, a where() beside it). `None` for any other text or
    /// field type.
    fn database_condition_text(&self, file: usize, raw: &str, ty: &Ty) -> Option<String> {
        let database_terms = raw.split('|').all(|term| {
            term.split_once("::")
                .is_some_and(|(q, _)| q.trim().trim_matches('"').eq_ignore_ascii_case("Database"))
        });
        (matches!(ty, Ty::Integer) && database_terms)
            .then(|| self.where_qualified_text(file, raw, ty))
            .flatten()
    }

    /// The assumption a where() value `text` rests on when it holds `Database::` and the name of a Moved table bound over a
    /// table of an app that is not seen (`Workspace::moved_number_over_unseen`): the condition compares its number.
    fn table_number_assumed(&self, file: usize, text: &str) -> Option<al_builtins::assumptions::Assumption> {
        let over_unseen = |name: &str| {
            let parts = crate::types::property_object_parts(name.trim());
            matches!(self.ws.resolve_ref(file, ObjKind::Table, &parts), Resolution::Found(t)
                if self.ws.objects[t].id.is_some_and(|id| self.ws.moved_number_over_unseen(self.ws.files[file].app, id)))
        };
        text.split('|')
            .filter_map(|term| term.split_once("::"))
            .any(|(q, name)| q.trim().trim_matches('"').eq_ignore_ascii_case("Database") && over_unseen(name))
            .then_some(al_builtins::assumptions::Assumption::MovedTableWithoutLiveApp)
    }

    /// The filter text of a where() value written with `::`. `Database::"X"` / `Report::"X"` etc. is the object's id, as for a
    /// CalcFormula const (corpus:table:"CDC Owner"); `"Enum"::Member` on a field of that enum names the member as
    /// `const(Member)` does; `filter(A | B)` of such terms is each term joined by `|` (al-runner issue 6999,
    /// corpus:"LT R6 Rel Qualified Const"). `None` for any other text, so the where() is not understood.
    fn where_qualified_text(&self, file: usize, text: &str, ty: &Ty) -> Option<String> {
        let terms: Vec<&str> = text.split('|').collect();
        let mut out = Vec::with_capacity(terms.len());
        for term in terms {
            let term = term.trim();
            let (qualifier, member) = term.split_once("::")?;
            let qualifier = qualifier.trim().trim_matches('"');
            if let Ty::Enum(field_enum) = ty {
                let same = matches!(
                    (
                        self.ws.resolve_relation_target(file, ObjKind::Enum, &[qualifier.to_string()]),
                        self.ws.resolve_relation_target(file, ObjKind::Enum, &crate::types::qualified_parts(field_enum)),
                    ),
                    (Resolution::Found(a), Resolution::Found(b)) if a == b
                );
                let member = member.trim().trim_matches('"').trim();
                if !same || member.is_empty() || member.contains(['\'', '"', ':']) {
                    return None;
                }
                out.push(if member.chars().all(|c| c.is_alphanumeric() || c == '_') {
                    member.to_string()
                } else {
                    format!("'{member}'")
                });
                continue;
            }
            out.push(match calc_const(self.ws, self.members, file, term, ty) {
                Ok(ir::Const::Integer(id)) => id.to_string(),
                Ok(ir::Const::BigInteger(id)) => id.to_string(),
                Ok(ir::Const::Decimal(id)) => id,
                _ => return None,
            });
        }
        Some(out.join("|"))
    }

    fn relation_arms_of(
        &self,
        oi: usize,
        with_filters: bool,
        text: &str,
        scope: Option<usize>,
    ) -> Vec<ir::RelationArm> {
        let Some(parsed) = (if with_filters {
            crate::relation::parse_lenient(text)
        } else {
            crate::relation::parse(text)
        }) else {
            return Vec::new();
        };
        // The names resolve in the scope of the object that set the relation: a table extension's `modify` of a base
        // field can name a table of the extension's own app (al-runner issue 6059).
        let file = scope.map_or(self.ws.objects[oi].file, |d| self.ws.objects[d].file);
        let own = &self.members[oi];
        let field_pos =
            |m: &crate::members::Members, name: &str| m.fields.iter().position(|x| x.name.eq_ignore_ascii_case(name));
        let mut arms = Vec::new();
        for a in parsed {
            let mut conditions = Vec::new();
            for (k, (name, value)) in a.conditions.iter().enumerate() {
                let Some(pos) = field_pos(own, name) else {
                    return Vec::new();
                };
                let raw_text = a.condition_raw.get(k).map(String::as_str).unwrap_or_default();
                let table_numbers = self.database_condition_text(file, raw_text, &own.fields[pos].ty);
                if a.filter_conditions.get(k).copied().unwrap_or(false) {
                    // `filter(Database::A | Database::B)` on an Integer field: the table numbers (corpus:table:"REC IfDb Line").
                    if let Some(numbers) = table_numbers {
                        conditions.push(ir::RelationCond {
                            field: pos,
                            value: ir::Const::Text(numbers),
                            filter: true,
                            assumes: self.table_number_assumed(file, raw_text),
                        });
                        continue;
                    }
                    // The filter text as written; AL quotes an identifier with `"`, the filter grammar with `'`.
                    let raw = raw_text.to_string();
                    // `filter(Type::Parent)`, one member qualified with the condition's own field, is `filter(Parent)`
                    // (corpus:"LT Y65 Rename Const Relation" RefFilter).
                    let raw = match field_qualified_member(&raw, name) {
                        // A member that is not a plain name keeps its AL quotes, which the next step turns into filter quotes.
                        Some(member) if member.chars().all(|c| c.is_alphanumeric() || c == '_') => member,
                        Some(member) => format!("\"{member}\""),
                        None => raw,
                    };
                    let raw = if raw.contains('"') { rewrite_quotes(&raw) } else { raw };
                    conditions.push(ir::RelationCond {
                        field: pos,
                        value: ir::Const::Text(raw),
                        filter: true,
                        assumes: None,
                    });
                    continue;
                }
                // Only a blank member that is the first one has an arm the runtime applies ([`blank_const_member`]).
                if blank_const_member(&own.fields[pos].ty, value).is_some_and(|p| p != Some(0)) {
                    return Vec::new();
                }
                // `const("Enum"::Value)` on an Enum field of that enum names the member as `const(Value)` does
                // (corpus:table:"LT SC Rel Host", corpus:"LT SC Enum Const Relation"/Validate_FirstBranch_StandardIsA, corpus:"LT SC Enum Const Relation"/Validate_SecondBranch_StandardNotA_KindIsB, corpus:"LT SC Enum Const Relation"/Validate_NoBranchApplies). Another enum is not pinned.
                let raw = a.condition_raw.get(k).map(String::as_str).unwrap_or_default();
                let qualified = match (&own.fields[pos].ty, raw.split_once("::")) {
                    // `const(Type::Parent)` on an Enum field and `const(Kind::Parent)` on an Option field, the member qualified with
                    // the condition's own field, name the member as `const(Parent)` does (record/table-relation/
                    // corpus:"LT Y65 Rename Const Relation" RefQualified, RefOptionQualified).
                    (Ty::Enum(_) | Ty::Option(_), Some(_)) if field_qualified_member(raw, name).is_some() => {
                        field_qualified_member(raw, name)
                    }
                    (Ty::Enum(field_enum), Some((qualifier, member))) => {
                        let parts: Vec<String> = vec![qualifier.trim().trim_matches('"').to_string()];
                        let same = matches!(
                            (
                                self.ws.resolve_relation_target(file, ObjKind::Enum, &parts),
                                self.ws.resolve_relation_target(
                                    file,
                                    ObjKind::Enum,
                                    &crate::types::qualified_parts(field_enum),
                                ),
                            ),
                            (Resolution::Found(a), Resolution::Found(b)) if a == b
                        );
                        if !same {
                            return Vec::new();
                        }
                        Some(member.trim().trim_matches('"').to_string())
                    }
                    _ => None,
                };
                // `const(Database::"X")` on an Integer field is the table's number (corpus:table:"REC IfDb Line").
                let value = match (&table_numbers, raw_text.contains('|')) {
                    (Some(number), false) => number.as_str(),
                    _ => qualified.as_deref().unwrap_or(value),
                };
                let Some((value, assumes)) = self.relation_condition_const(oi, pos, scope.unwrap_or(oi), value) else {
                    return Vec::new();
                };
                conditions.push(ir::RelationCond {
                    field: pos,
                    value,
                    filter: false,
                    assumes: assumes.or_else(|| self.table_number_assumed(file, raw_text)),
                });
            }
            // The whole path names a table, or all but the last part do and the last is a field.
            let (table, field) = match self.ws.relation_path_target(file, &a.path) {
                Some((t, Some(name))) => match field_pos(&self.members[t], name) {
                    Some(p) => (Some(t), Some(p)),
                    None => return Vec::new(),
                },
                Some((t, None)) => (Some(t), None),
                None => (None, None),
            };
            // A relation onto SystemRowVersion relates to the primary key instead (BC encodes
            // the field as id 0): corpus:"CFSF Tests"/Record_Validate_TableRelationOntoSystemRowVersion.
            let field = match (table, field) {
                (Some(t), Some(p)) if self.members[t].fields[p].id == 2_000_000_005 => None,
                (_, f) => f,
            };
            let wheres = match (&a.wheres, table) {
                (Some(ws), Some(t)) => ws
                    .iter()
                    .map(|w| match w {
                        crate::relation::ParsedWhere::Value {
                            related, text, filter, ..
                        } => {
                            let p = field_pos(&self.members[t], related)?;
                            let date = matches!(self.members[t].fields[p].ty, Ty::Date);
                            // `Database::"X"` / `Report::"X"` etc.: the object's id, as for a
                            // CalcFormula const (corpus:table:"CDC Owner").
                            // `filter(0D)` and `filter(<> 0D)` on a Date field select the empty date or the others, as `''` and `<>''`
                            // do (al-runner issue 7459; corpus:"REC WhEmpty Tests"/WhereDate_OtherEmptyForms_RecordValidate). `const(0D)`
                            // raises an Evaluate error on BC (corpus:"REC WhEmpty Tests"/WhereDate_ConstAndTwoConditions_RecordValidate): not built, it stays refused.
                            let zero_date = date && *filter && text.trim() == "0D";
                            let not_zero_date =
                                date && *filter && text.trim().strip_prefix("<>").is_some_and(|r| r.trim() == "0D");
                            let text = if zero_date {
                                "''".to_string()
                            } else if not_zero_date {
                                "<>''".to_string()
                            } else if !text.starts_with('\'') && text.contains("::") {
                                self.where_qualified_text(file, text, &self.members[t].fields[p].ty)?
                            } else if text.contains('"') {
                                // `filter(Inventory | "Non-Inventory")`: AL quotes an identifier with `"`,
                                // the filter grammar with `'` (corpus
                                // the file header of corpus:"CFQ Quoted Filter Tests" pins it for a
                                // CalcFormula filter; docs/probes-needed.md for the TableRelation).
                                rewrite_quotes(text)
                            } else if text.is_empty() {
                                // `const('')` / `filter('')` select the blank value (corpus record/table-relation/
                                // corpus:"LT Relation Where Empty"/Relation_ErrorTextOfFailedValidate, CalcFormula_CountWhereEmptyTerms).
                                "''".to_string()
                            } else if !text.is_empty() && text.trim().is_empty() {
                                // `filter(" ")` / `const(" ")` name the member or value of one blank; the unquoted text would be an
                                // empty filter term (Service Contract Line: `Blocked = filter(" ")`).
                                format!("'{text}'")
                            } else {
                                text.clone()
                            };
                            Some(ir::RelationWhere::Value {
                                related: p,
                                text,
                                filter: *filter,
                            })
                        }
                        // One AL string with a doubled quote in it is the filter its content spells: `filter('<>''''')` is
                        // `<>''` (not empty), on a field of the related table and on one a tableextension adds,
                        // `filter('''''')` is `''` (the empty value) and `filter('=''''')` is `=''` (equal to the empty value),
                        // each read as a SetFilter text on the related field's type: Date, Time, DateTime, Code, Text, Duration
                        // and DateFormula select the empty value or the others, Integer, Decimal, Guid and Option raise the filter
                        // error of that type (al-runner issue 7459; corpus:table:"REC WhEmpty Response",
                        // corpus:"REC WhEmpty Tests"/WhereDate_EmptyQuotesFilter_RecordValidate, corpus:"REC WhEmpty Tests", corpus:"REC WhEmpty Tests"/WhereOpt_EmptyQuotesFilter_FieldRefValidate). `filter('<>''')` raises InvalidFilterExpression on BC and every other
                        // content is not measured, so both stay refused (al-runner issue 6924;
                        // record/table-relation/TableRelationQuotes.al:1188-1189 conditional arm, :1203-1204 extension and
                        // own field, :1225 `''`, :1221 `<>'''`; objects corpus:table:"LT TRX Src").
                        // `=''` is built only on the types corpus:table:"REC WhEmpty Response" pins it for; on any other type
                        // (Enum, an Option with a blank first member, RecordId, ...) it stays refused.
                        crate::relation::ParsedWhere::QuotedFilter { related, text }
                            if matches!(text.as_str(), "<>''" | "''" | "=''") =>
                        {
                            let p = field_pos(&self.members[t], related)?;
                            let equal_empty_pinned = matches!(
                                self.members[t].fields[p].ty,
                                Ty::Date
                                    | Ty::Time
                                    | Ty::DateTime
                                    | Ty::Code(_)
                                    | Ty::Text(_)
                                    | Ty::Duration
                                    | Ty::DateFormula
                            );
                            (text != "=''" || equal_empty_pinned).then(|| ir::RelationWhere::Value {
                                related: p,
                                text: text.clone(),
                                filter: true,
                            })
                        }
                        crate::relation::ParsedWhere::QuotedFilter { .. } => None,
                        crate::relation::ParsedWhere::Field { related, own: o } => Some(ir::RelationWhere::Field {
                            related: field_pos(&self.members[t], related)?,
                            own: field_pos(own, o)?,
                        }),
                    })
                    .collect(),
                (Some(ws), None) if ws.is_empty() => Some(Vec::new()),
                _ => None,
            };
            // A filter text with an AL-quoted identifier read as a filter text. Pinned for an Enum or Option field of the
            // related table when the text is members joined by `|`, a quoted one alone, or `<>` and a quoted one
            // (record/table-relation/TableRelationQuotes.al:41-46, :126-207; misc/lt-probes-needed-6/
            // corpus:table:"LT PnF Rel Source"; corpus:table:"LT P100 Rel Op",
            // corpus:table:"LT P100 Rel En", corpus:table:"LT BN3 Rel En2"), and the ranges and `&` forms of `quoted_relation_text_pinned`
            // (TableRelationQuotes.al:279-397). Any other form stays under the assumption.
            let quoted = a.wheres.iter().flatten().any(|w| {
                matches!(w, crate::relation::ParsedWhere::Value { related, text, .. }
                    if !text.starts_with('\'') && !text.contains("::") && text.contains('"')
                        && !table
                            .and_then(|t| field_pos(&self.members[t], related).map(|p| &self.members[t].fields[p].ty))
                            .is_some_and(|ty| quoted_relation_text_pinned(text, ty)))
            }) || a.condition_raw.iter().zip(&a.filter_conditions).zip(&a.conditions).any(
                |((raw, filter), (name, _))| {
                    *filter
                        && raw.contains('"')
                        && !field_pos(own, name).is_some_and(|p| {
                            quoted_condition_text_pinned(raw, &own.fields[p].ty)
                                || self.database_condition_text(file, raw, &own.fields[p].ty).is_some()
                        })
                },
            );
            arms.push(ir::RelationArm {
                conditions,
                table,
                table_name: a.path.join("."),
                field,
                wheres,
                assumes: {
                    let mut v = Vec::new();
                    if quoted {
                        v.push(al_builtins::assumptions::Assumption::TableRelationQuotes);
                    }
                    v
                },
            });
        }
        arms
    }

    /// The relation of a field the runtime does not understand (`relation_arms` is empty), as far
    /// as the Table Relations Metadata table lists it: per arm the related table and field and the
    /// own fields its conditions name, whatever their constants. Empty when even that is unclear.
    pub(crate) fn relation_meta(&self, oi: usize, f: &crate::members::FieldInfo) -> Vec<ir::MetaRelationArm> {
        let Some((text, scope)) = f.relation_texts().next() else {
            return Vec::new();
        };
        let Some(parsed) = crate::relation::parse_lenient(text) else {
            return Vec::new();
        };
        let file = scope.map_or(self.ws.objects[oi].file, |d| self.ws.objects[d].file);
        let own = &self.members[oi];
        let field_pos =
            |m: &crate::members::Members, name: &str| m.fields.iter().position(|x| x.name.eq_ignore_ascii_case(name));
        let mut arms = Vec::new();
        for a in parsed {
            let mut conditions = Vec::new();
            let mut filters = Vec::new();
            let mut values = Vec::new();
            let mut blank_member = Vec::new();
            for (k, (name, text)) in a.conditions.iter().enumerate() {
                let Some(pos) = field_pos(own, name) else {
                    return Vec::new();
                };
                conditions.push(pos);
                let is_filter = a.filter_conditions.get(k).copied().unwrap_or(false);
                filters.push(is_filter);
                let blank = blank_const_member(&own.fields[pos].ty, text).flatten();
                blank_member.push(blank.filter(|_| !is_filter));
                // The value the table lists: the ordinal of an option member, the ordinals of an alternative
                // `A | B` of members joined by `|` (corpus:"PW Platform Tables Probe"/TableRelationsMetadata_FilterCondition). Any other
                // shape of a filter is not pinned.
                // An enum field's members are its values' names when every value is its position, as the
                // ordinals of an option (corpus:"LT PnE Platform Probes"/TableRelations_FilterConditions: `filter(Alpha | Beta)`
                // is `0|1`, `const(Beta)` is `1`). An enum whose values are not its positions is not pinned.
                let enum_members: Option<Vec<String>> = match &own.fields[pos].ty {
                    Ty::Enum(name) => {
                        match self
                            .ws
                            .resolve_relation_target(file, ObjKind::Enum, &crate::types::qualified_parts(name))
                        {
                            Resolution::Found(e) => {
                                let vals = &self.members[e].enum_values;
                                vals.iter()
                                    .enumerate()
                                    .all(|(i, (v, _))| *v as usize == i)
                                    .then(|| vals.iter().map(|(_, n)| n.trim().to_string()).collect())
                            }
                            _ => None,
                        }
                    }
                    _ => None,
                };
                let members = match &own.fields[pos].ty {
                    Ty::Option(m) => Some(m),
                    Ty::Enum(_) => enum_members.as_ref(),
                    _ => None,
                };
                let ordinal = |word: &str| {
                    let word = word.trim().trim_matches('"');
                    members?
                        .iter()
                        .position(|m| m.eq_ignore_ascii_case(word))
                        .map(|i| i.to_string())
                };
                values.push(if is_filter && members.is_some() {
                    // Members by ordinal, with the alternatives `|` and ranges `..` kept: `A .. B` is `0..1`
                    // (corpus:"W6 Table Relations Meta"/Relations_ConditionOnTheSourceField, BC 27.5 and 29.0).
                    text.split('|')
                        .map(|alt| {
                            alt.split("..")
                                .map(&ordinal)
                                .collect::<Option<Vec<_>>>()
                                .map(|v| v.join(".."))
                        })
                        .collect::<Option<Vec<_>>>()
                        .map(|v| v.join("|"))
                } else if is_filter {
                    // A filter on a field that is no option shows its text as written, without the quotes of a
                    // quoted literal: `filter('X|Y')` is `X|Y`, `filter('<>X')` is `<>X`.
                    // Alternatives lose the spaces around `|` and their quotes: `filter(5 | 7)` is `5|7`,
                    // `filter('A' | 'B')` is `A|B` (corpus:"LT PnE Platform Probes"/TableRelations_FilterConditions).
                    Some(
                        split_unquoted_bars(text)
                            .iter()
                            .map(|alt| {
                                let alt = alt.trim();
                                match alt.strip_prefix('\'').and_then(|r| r.strip_suffix('\'')) {
                                    Some(inner) => inner.replace("''", "'"),
                                    None => alt.to_string(),
                                }
                            })
                            .collect::<Vec<_>>()
                            .join("|"),
                    )
                } else {
                    ordinal(text)
                });
            }
            let resolve = |parts: &[String]| match self.ws.resolve_relation_target(file, ObjKind::Table, parts) {
                Resolution::Found(t) => Some(t),
                _ => None,
            };
            let (table, field) = match resolve(&a.path) {
                Some(t) => (t, None),
                None if a.path.len() > 1 => match resolve(&a.path[..a.path.len() - 1]) {
                    Some(t) => match field_pos(&self.members[t], &a.path[a.path.len() - 1]) {
                        Some(p) => (t, Some(p)),
                        None => return Vec::new(),
                    },
                    None => return Vec::new(),
                },
                None => return Vec::new(),
            };
            arms.push(ir::MetaRelationArm {
                conditions,
                filters,
                values,
                blank_member,
                table,
                field,
            });
        }
        arms
    }

    /// The constant of the `const(x)` condition on field `pos` of table `oi`, in a relation that object `setter` set (the table
    /// or one of its extensions), with the assumption it rests on. An Enum member is a value of the field's own enum, the one
    /// [`Self::field_rt`] gives. How the setter's file names that enum decides whether that is pinned:
    /// * the file names the field's enum: pinned (corpus:"LT TR Arms" and the rest of that folder);
    /// * a table extension's file that cannot name it (no `using` of its namespace: Base Application's "Mfg. Item Journal
    ///   Line" on Item Journal Line."Order Type", al-runner issue 8297), or whose own namespace declares another enum of that
    ///   name, on a field the table declares: the member is still the field's enum's (corpus PR 1437, merged,
    ///   not pinned yet: table-objects/extensions/ExtRelationEnumNamespace_Tests.al:49-260, :369, :400, :424), under assumption relation-condition-enum-of-declaring-file;
    /// * a file that names another enum of that name any other way keeps main's answer, that enum's member; a name the file
    ///   finds twice is not understood.
    fn relation_condition_const(
        &self,
        oi: usize,
        pos: usize,
        setter: usize,
        text: &str,
    ) -> Option<(ir::Const, Option<al_builtins::assumptions::Assumption>)> {
        let field = &self.members[oi].fields[pos];
        let Ty::Enum(name) = &field.ty else {
            return init_const(text, &field.ty).map(|c| (c, None));
        };
        // Both sides trimmed: the blank member `" "` is named `" "` in `const(" ")` (Base Application
        // "Standard Service Line"."No.").
        let member = |e: usize| {
            self.members[e]
                .enum_values
                .iter()
                .find(|(_, n)| n.trim().eq_ignore_ascii_case(text.trim()))
                .map(|(v, _)| ir::Const::Enum(e as u32, *v as i32))
        };
        let file = self.ws.objects[setter].file;
        let own = match self.field_rt(oi, field) {
            RtType::Enum(e) => Some(e as usize),
            _ => None,
        };
        let measured = self.ws.objects[setter].kind == ObjKind::TableExtension && field.declared_in == Some(oi);
        let assumed = |e: usize| {
            member(e).map(|c| {
                (
                    c,
                    Some(al_builtins::assumptions::Assumption::RelationConditionEnumOfDeclaringFile),
                )
            })
        };
        // A dependency's file resolves the enum among the apps it saw (its `using`s included), so that an enum of another
        // namespace is found (Gen. Journal Line."IC Account No.", issue 23).
        match self
            .ws
            .resolve_relation_target(file, ObjKind::Enum, &crate::types::qualified_parts(name))
        {
            Resolution::Found(e) if Some(e) == own => member(e).map(|c| (c, None)),
            Resolution::Found(e) => match own {
                Some(own) if measured && self.own_namespace_declares(file, e) => assumed(own),
                _ => member(e).map(|c| (c, None)),
            },
            Resolution::Missing => own.filter(|_| measured).and_then(assumed),
            Resolution::Ambiguous(_) => None,
        }
    }

    /// Object `object` is declared in the namespace `file` declares (not the global one).
    fn own_namespace_declares(&self, file: usize, object: usize) -> bool {
        match (&self.ws.files[file].namespace, &self.ws.objects[object].namespace) {
            (Some(a), Some(b)) => a.eq_ignore_ascii_case(b),
            _ => false,
        }
    }

    /// The position of field `id`.
    pub(crate) fn readable_field_pos(&mut self, table: usize, id: u32) -> L<usize> {
        // A column of a platform table that no corpus test pins is refused, not defaulted. The
        // table's own triggers read its columns as they are declared.
        let platform = self.ws.objects[table]
            .id
            .filter(|_| self.oi != table && self.ws.platform_table(table));
        if let Some(why) = platform.and_then(|t| al_builtins::platform::unpinned_column(t, id)) {
            return Err(why);
        }
        // A column pinned on a corpus branch whose bump is pending: the read rests on its assumption.
        if let Some(a) = platform.and_then(|t| al_builtins::platform::assumption_of_column(t, id)) {
            self.assume(a);
        }
        self.field_pos(table, id).ok_or_else(|| "field position".to_string())
    }

    /// The position of field `id` named as an argument of builtin `builtin`: as [`Self::readable_field_pos`], but `FieldNo`
    /// reads the number, not the column's value, so an unpinned platform column is not refused there (Base Application's
    /// Data Classification Eval. Data: `DummyPublishedApplication.FieldNo(Blob)`, batch-5a G5-01; FieldNo is the field's
    /// number as declared).
    pub(crate) fn named_field_pos(&mut self, table: usize, id: u32, builtin: &str) -> L<usize> {
        if builtin == "Record.FieldNo#1" {
            return self.field_pos(table, id).ok_or_else(|| "field position".to_string());
        }
        self.readable_field_pos(table, id)
    }

    /// The triggers named `trigger` that `modify(field)` blocks of the table's `extensions` declare.
    pub(crate) fn ext_field_triggers(
        &self,
        extensions: &[usize],
        field: &str,
        trigger: &str,
        routine_at: &RoutineAt,
    ) -> Vec<(usize, usize)> {
        let mut out = Vec::new();
        for &e in extensions {
            if !self.ws.usable(e) {
                continue;
            }
            for sec in ast::sections_in(self.ws.object_ast(e).syntax()) {
                if !sec.name().eq_ignore_ascii_case("modify")
                    || !sec.args().first().is_some_and(|a| a.eq_ignore_ascii_case(field))
                {
                    continue;
                }
                for t in sec.triggers().filter(|t| t.name().eq_ignore_ascii_case(trigger)) {
                    let offset: usize = t.syntax().text_range().start().into();
                    if let Some(r) = routine_at.get(&(e, offset)) {
                        out.push((e, r));
                    }
                }
            }
        }
        out
    }

    /// The CaptionClass and AutoFormatExpression settings of the table `oi`, of every object that declares one of its
    /// fields and of its `extensions`, read once per table: each field reads them from here, not from a new walk of the
    /// object's sections (a walk per field made the lowering of a table quadratic in its fields: Base Application's
    /// tables doubled the instructions of a full corpus run with Microsoft's apps).
    fn field_exprs(&self, oi: usize, extensions: &[usize]) -> FieldExprsByObject {
        let mut out = FieldExprsByObject::default();
        let declared = self.members[oi].fields.iter().map(|f| f.declared_in.unwrap_or(oi));
        for o in std::iter::once(oi).chain(declared).chain(extensions.iter().copied()) {
            if out.contains_key(&o) || !self.ws.usable(o) {
                continue;
            }
            let obj = self.ws.object_ast(o);
            let mut format_settings = Vec::new();
            for s in ast::sections_in(obj.syntax()) {
                let at = if s.name().eq_ignore_ascii_case("field") {
                    1
                } else if s.name().eq_ignore_ascii_case("modify") {
                    0
                } else {
                    continue;
                };
                if !s
                    .properties()
                    .any(|p| p.name().eq_ignore_ascii_case("AutoFormatExpression"))
                {
                    continue;
                }
                if let Some(n) = s.args().get(at) {
                    format_settings.push(n.clone());
                }
            }
            out.insert(
                o,
                FieldExprs {
                    caption_routines: crate::pages::field_caption_class_routines(&obj),
                    caption_settings: crate::pages::field_caption_class_settings(&obj),
                    format_routines: crate::pages::field_auto_format_routines(&obj),
                    format_settings,
                },
            );
        }
        out
    }

    /// The routine that evaluates field `f`'s `CaptionClass` expression: of the object that declares the field, or of the
    /// last of the table's `extensions` whose `modify` block sets one.
    fn field_caption_class(
        &self,
        oi: usize,
        f: &crate::members::FieldInfo,
        extensions: &[usize],
        routine_at: &RoutineAt,
        exprs: &FieldExprsByObject,
    ) -> Option<(usize, usize)> {
        self.field_expression_routine(oi, f, extensions, routine_at, exprs, |e| &e.caption_routines)
    }

    /// The routine that evaluates field `f`'s `AutoFormatExpression` expression, found as `field_caption_class`.
    fn field_auto_format(
        &self,
        oi: usize,
        f: &crate::members::FieldInfo,
        extensions: &[usize],
        routine_at: &RoutineAt,
        exprs: &FieldExprsByObject,
    ) -> Option<(usize, usize)> {
        self.field_expression_routine(oi, f, extensions, routine_at, exprs, |e| &e.format_routines)
    }

    /// Why field `f`'s `AutoFormatExpression` is refused: the table and its `extensions` set it two or more times and
    /// one is an expression (which one BC reads is not pinned).
    fn field_auto_format_refusal(
        &self,
        oi: usize,
        f: &crate::members::FieldInfo,
        extensions: &[usize],
        exprs: &FieldExprsByObject,
    ) -> Option<String> {
        let declared = f.declared_in.unwrap_or(oi);
        let (mut settings, mut expressions) = (0, 0);
        for o in std::iter::once(declared).chain(extensions.iter().copied().filter(|&e| e != declared)) {
            let Some(e) = exprs.get(&o) else {
                continue;
            };
            settings += e
                .format_settings
                .iter()
                .filter(|n| n.eq_ignore_ascii_case(&f.name))
                .count();
            expressions += e
                .format_routines
                .iter()
                .filter(|(n, _, _)| n.eq_ignore_ascii_case(&f.name))
                .count();
        }
        (settings >= 2 && expressions >= 1).then(|| {
            format!(
                "the format of field {}, whose AutoFormatExpression is set {settings} times by the table and its extensions, one of them an expression (which one BC reads is not pinned)",
                f.name
            )
        })
    }

    /// The routine `routines` names for field `f`: of the object that declares the field, or of the last of the table's
    /// `extensions` whose `modify` block sets one.
    fn field_expression_routine(
        &self,
        oi: usize,
        f: &crate::members::FieldInfo,
        extensions: &[usize],
        routine_at: &RoutineAt,
        exprs: &FieldExprsByObject,
        routines: fn(&FieldExprs) -> &Vec<(String, String, String)>,
    ) -> Option<(usize, usize)> {
        let declared = f.declared_in.unwrap_or(oi);
        let mut found = None;
        for o in std::iter::once(declared).chain(extensions.iter().copied().filter(|&e| e != declared)) {
            let Some(e) = exprs.get(&o) else {
                continue;
            };
            for (field, name, _) in routines(e) {
                if !field.eq_ignore_ascii_case(&f.name) {
                    continue;
                }
                let obj = self.ws.object_ast(o);
                if let Some(r) = obj.routines().find(|r| r.name() == *name) {
                    let offset: usize = r.syntax().text_range().start().into();
                    if let Some(r) = routine_at.get(&(o, offset)) {
                        found = Some((o, r));
                    }
                }
            }
        }
        found
    }

    /// Why the caption of field `f` is refused: the table or table extension that declares it and the `modify` blocks of
    /// its `extensions` set its `CaptionClass` two or more times, and one is an expression. Which one BC reads is not
    /// pinned (the corpus pins one expression, pages/extensions/TableExtCaptionClass.al:124-149).
    fn field_caption_class_refusal(
        &self,
        oi: usize,
        f: &crate::members::FieldInfo,
        extensions: &[usize],
        exprs: &FieldExprsByObject,
    ) -> Option<String> {
        let declared = f.declared_in.unwrap_or(oi);
        let (mut settings, mut expressions) = (0, 0);
        for o in std::iter::once(declared).chain(extensions.iter().copied().filter(|&e| e != declared)) {
            let Some(e) = exprs.get(&o) else {
                continue;
            };
            settings += e
                .caption_settings
                .iter()
                .filter(|n| n.eq_ignore_ascii_case(&f.name))
                .count();
            expressions += e
                .caption_routines
                .iter()
                .filter(|(n, _, _)| n.eq_ignore_ascii_case(&f.name))
                .count();
        }
        (settings >= 2 && expressions >= 1).then(|| {
            format!(
                "the caption of field {}, whose CaptionClass is set {settings} times by the table and its extensions, one of them an expression (which one BC reads is not pinned)",
                f.name
            )
        })
    }

    /// What a field's `TableRelation` gives the runtime: the arms, the arms of a relation with filter
    /// conditions, and the metadata of a relation the runtime does not understand. They read the properties of the
    /// field as the table and its extensions leave them (a `modify` block can change `TableRelation`).
    pub(crate) fn field_relations(
        &self,
        oi: usize,
        f: &crate::members::FieldInfo,
    ) -> (Vec<ir::RelationArm>, Vec<ir::RelationArm>, Vec<ir::MetaRelationArm>) {
        let arms = self.relation_arms(oi, f, false);
        let runtime = if arms.is_empty() && f.table_relation {
            self.relation_arms(oi, f, true)
        } else {
            Vec::new()
        };
        let meta = if arms.is_empty() && f.table_relation {
            self.relation_meta(oi, f)
        } else {
            Vec::new()
        };
        (arms, runtime, meta)
    }

    /// The runtime type of a field. An enum named by a field that a table extension of another app adds is
    /// resolved from the extension's file: the table's own app cannot see it.
    fn field_rt(&self, oi: usize, f: &crate::members::FieldInfo) -> RtType {
        let file = self.ws.objects[f.declared_in.unwrap_or(oi)].file;
        if let Some(r) = super::shared::scalar_rt(self.ws, file, &f.ty) {
            return r.unwrap_or(RtType::Variant);
        }
        self.rt(&f.ty).unwrap_or(RtType::Variant)
    }

    /// The exact source-field shapes of AtSignAloneTypes.al that may lower `filter('@')` or `filter('<>@')`. Main's sum
    /// shapes without an OptionCaption keep its path; every added Option/Enum shape is the probe's exact declaration.
    fn calc_formula_at_sign_measured(
        &self,
        source: usize,
        field: &crate::members::FieldInfo,
        method: ir::CalcMethod,
    ) -> bool {
        let rt = self.field_rt(source, field);
        if !al_builtins::filter::calc_formula_at_sign_measured(&rt) {
            return false;
        }
        match &field.ty {
            Ty::Option(names) => {
                let no_caption = al_builtins::filter::shows_member_names(&field.properties);
                if method == ir::CalcMethod::Sum && no_caption {
                    return true;
                }
                if names.as_slice() != ["A", "B"] {
                    return false;
                }
                let captions: Vec<&str> = field
                    .properties
                    .iter()
                    .filter_map(|(k, v)| k.eq_ignore_ascii_case("OptionCaption").then_some(v.as_str()))
                    .collect();
                let ml = field
                    .properties
                    .iter()
                    .any(|(k, _)| k.eq_ignore_ascii_case("OptionCaptionML"));
                !ml && match captions.as_slice() {
                    [] => true,
                    [text] => text.trim().strip_prefix('\'').and_then(|s| s.strip_suffix('\'')) == Some("Alpha,Beta"),
                    _ => false,
                }
            }
            Ty::Enum(_) => {
                let RtType::Enum(e) = rt else { return false };
                let e = e as usize;
                if self.ws.is_dependency(e)
                    || self.ws.objects[e].app != self.ws.objects[source].app
                    || !self.ws.extensions_of(e).is_empty()
                {
                    return false;
                }
                let extensible_false = self.ws.object_ast(e).properties().any(|p| {
                    p.name().eq_ignore_ascii_case("Extensible") && p.value_text().trim().eq_ignore_ascii_case("false")
                });
                let members = &self.members[e];
                extensible_false
                    && members.enum_values
                        == [
                            (0, "None".to_string()),
                            (1, "Alpha".to_string()),
                            (2, "Beta".to_string()),
                        ]
                    && members.enum_captions == [(1, "First".to_string()), (2, "Second".to_string())]
                    && members.enum_captions_ml.is_empty()
            }
            _ => true,
        }
    }

    /// `--tdd` (ADR-051 decision 10): why a long write into field `f` of table `oi` is refused, when it is a stub Text or
    /// Code field (`ir::Field::tdd_length_unknown`).
    fn tdd_length_unknown(&self, oi: usize, f: &crate::members::FieldInfo) -> Option<String> {
        let d = self.checked.tdd_decls.as_ref().filter(|d| !d.fields.is_empty())?;
        if !matches!(f.ty, Ty::Text(_) | Ty::Code(_)) || !d.fields.contains_key(&(oi, f.id)) {
            return None;
        }
        Some(crate::check::tdd_decl::stub_field_reason(&f.name))
    }

    pub(crate) fn table_schema(
        &self,
        oi: usize,
        obj: &ast::Object,
        extensions: Vec<usize>,
        routine_at: &RoutineAt,
    ) -> (ir::Table, Vec<usize>) {
        let m = &self.members[oi];
        let exprs = self.field_exprs(oi, &extensions);
        let fields = m
            .fields
            .iter()
            .map(|f| {
                let (calc, refusal) = match (&f.class, &f.calc_formula) {
                    (crate::members::FieldClass::FlowField, Some(text)) => {
                        match self.lower_calc(oi, f.declared_in.unwrap_or(oi), text) {
                            Ok(c) => (Some(c), None),
                            Err(e) => (None, Some(e)),
                        }
                    }
                    _ => (None, None),
                };
                let (relation_texts, relation_set_by) = f.modified_relation();
                let (arms, runtime_arms, meta) = if self.early_relations {
                    self.field_relations(oi, f)
                } else {
                    (Vec::new(), Vec::new(), Vec::new())
                };
                ir::Field {
                    id: f.id,
                    name: f.name.clone(),
                    ty: self.field_rt(oi, f),
                    stored: f.class == crate::members::FieldClass::Normal,
                    init: f.init_value.as_ref().and_then(|v| {
                        if let Ty::Option(m) = &f.ty {
                            if let Some(c) = option_init_ordinal(v, m) {
                                return c;
                            }
                        }
                        init_const(v, &f.ty).or_else(|| match f.ty {
                            // A member of the field's enum, by name; a blank-named member too
                            // (corpus:"BEI Blank Enum Init Tests").
                            // A member named in single quotes, `InitValue = 'G/L Account';` (al-runner issue 6585;
                            // corpus:"LT Y47 Enum Init Quoted"/Y47_InitValue_SingleQuoted_AfterInit, corpus:"LT Y47 Enum Init Quoted"/Y47_InitValue_SingleQuoted_FreshVariable, corpus:"LT Y47 Enum Init Quoted"/Y47_InitValue_SingleQuoted_InsertGet, corpus:"LT Y47 Enum Init Quoted"/CountGl, corpus:"LT Y47 Enum Init Quoted"/Y47_InitValue_SingleQuoted_RecordRefInit, corpus:"LT Y47 Enum Init Quoted"/Y47_InitValue_Lower, corpus:"LT Y47 Enum Init Quoted"/Y47_InitValue_Space).
                            Ty::Enum(_) => {
                                let file = self.ws.objects[f.declared_in.unwrap_or(oi)].file;
                                let v = v.trim();
                                let named = v
                                    .strip_prefix('\'')
                                    .and_then(|x| x.strip_suffix('\''))
                                    .filter(|x| !x.contains('\''));
                                match named {
                                    // A member's name, in any case and with spaces around it
                                    // (corpus:"LT Y47 Enum Init Quoted"/Y47_InitValue_Lower,
                                    // corpus:"LT Y47 Enum Init Quoted"/Y47_InitValue_Space). A number and an unknown name stay refused.
                                    Some(n) => {
                                        self.calc_const(file, &format!("\"{}\"", n.trim()), &f.ty)
                                            .ok()
                                            .filter(|c| {
                                                matches!(c, ir::Const::Enum(e, o) if self.members[*e as usize]
                                            .enum_values
                                            .iter()
                                            .any(|(v, name)| *v as i32 == *o && name.eq_ignore_ascii_case(n.trim())))
                                            })
                                    }
                                    None => self.calc_const(file, v, &f.ty).ok(),
                                }
                            }
                            _ => None,
                        })
                    }),
                    auto_increment: f.auto_increment,
                    relation: f.table_relation,
                    init_text: f.init_value.clone(),
                    relation_table: f.relation_table.clone(),
                    relation_tables: f.relation_tables.clone(),
                    properties: f.properties.clone(),
                    relation_arms: arms,
                    relation_runtime: runtime_arms,
                    relation_meta: meta,
                    relation_texts,
                    relation_set_by,
                    on_validate: match (f.declared_in, f.on_validate) {
                        (Some(o), Some(off)) => routine_at.get(&(o, off)).map(|r| (o, r)),
                        _ => None,
                    },
                    ext_before_validate: self.ext_field_triggers(&extensions, &f.name, "OnBeforeValidate", routine_at),
                    ext_after_validate: self.ext_field_triggers(&extensions, &f.name, "OnAfterValidate", routine_at),
                    on_lookup: match (f.declared_in, f.on_lookup) {
                        (Some(o), Some(off)) => routine_at.get(&(o, off)).map(|r| (o, r)),
                        _ => None,
                    },
                    caption_class: self.field_caption_class(oi, f, &extensions, routine_at, &exprs),
                    caption_class_refusal: self.field_caption_class_refusal(oi, f, &extensions, &exprs),
                    auto_format_expression: self.field_auto_format(oi, f, &extensions, routine_at, &exprs),
                    auto_format_refusal: self.field_auto_format_refusal(oi, f, &extensions, &exprs),
                    tdd_length_unknown: self.tdd_length_unknown(oi, f),
                    flow_filter: f.class == crate::members::FieldClass::FlowFilter,
                    calc,
                    calc_refusal: refusal,
                    declared_in: f.declared_in.map(|o| o as u32),
                    caption_modified: f.caption_modified,
                }
            })
            .collect();
        let mut keys = Vec::new();
        let mut unique_keys = Vec::new();
        let mut key_props: Vec<Vec<(String, String)>> = Vec::new();
        let mut removed_key_declared_in: Vec<u32> = Vec::new();
        let mut removed_keys: Vec<ir::RemovedKey> = Vec::new();
        // The table types whose Removed key rows are measured: the default, Normal and Temporary.
        let has_removed_key_rows = obj
            .properties()
            .all(|p| !p.name().eq_ignore_ascii_case("TableType") || ir::key_rows_measured(Some(&p.value_text())));
        // The object that declares each key (the table or one of its extensions).
        let mut key_owners: Vec<usize> = Vec::new();
        // The same with the Removed keys that have a row, in the order the Key table lists them.
        let mut row_owners: Vec<usize> = Vec::new();
        // BC takes the extensions of one app in the order of their source paths (assumption table-extension-key-order).
        let mut by_path = extensions.clone();
        for run in by_path.chunk_by_mut(|&a, &b| self.ws.objects[a].app == self.ws.objects[b].app) {
            run.sort_by_cached_key(|&o| self.ws.key_order_path(o));
        }
        // The primary key the compiler adds is declared by no object.
        let mut added_key = false;
        for (nth, o) in std::iter::once(oi).chain(by_path).enumerate() {
            for sec in self
                .ws
                .object_ast(o)
                .sections()
                .filter(|s| s.name().eq_ignore_ascii_case("keys"))
            {
                for k in sec.sections().filter(|k| k.name().eq_ignore_ascii_case("key")) {
                    // A Removed key is gone: it takes no index position
                    // (corpus the file header of corpus:"Test Key RowVersion Removed", corpus:"Test Key RowVersion Removed"/TableKey_OnSystemModifiedAt_IsEnumerated, corpus:"Test Key RowVersion Removed"/TableKey_OnSystemModifiedAt_TableWithModifyExtension_IsEnumerated, corpus:"Test Key RowVersion Removed"/TableExtensionKey_OnSystemRowVersion_OverBaseAppTable_IsEnumerated).
                    let args = k.args();
                    let names: Vec<&str> = args
                        .get(1)
                        .map(|a| a.split(',').map(|n| n.trim().trim_matches('"')).collect())
                        .unwrap_or_default();
                    let pos: Vec<usize> = names
                        .iter()
                        .filter_map(|n| m.fields.iter().position(|f| f.name.eq_ignore_ascii_case(n)))
                        .collect();
                    let resolved = pos.len() == names.len() && !pos.is_empty();
                    let props = || k.properties().map(|p| (p.name(), p.value_text())).collect::<Vec<_>>();
                    let unique = k.properties().any(|p| {
                        p.name().eq_ignore_ascii_case("Unique") && p.value_text().trim().eq_ignore_ascii_case("true")
                    });
                    if k.properties().any(|p| {
                        p.name().eq_ignore_ascii_case("ObsoleteState")
                            && p.value_text().trim().eq_ignore_ascii_case("Removed")
                    }) {
                        removed_key_declared_in.push(o as u32);
                        // It keeps a row of the Key virtual table at its declared place (assumption
                        // key-table-removed-key-row). Before the first key: BC's compiler rejects it (AL0691).
                        if resolved && has_removed_key_rows && !keys.is_empty() {
                            row_owners.push(o);
                            removed_keys.push(ir::RemovedKey {
                                before: keys.len() as u32,
                                fields: pos,
                                props: props(),
                                unique,
                            });
                        }
                        continue;
                    }
                    if resolved {
                        keys.push(pos);
                        key_owners.push(o);
                        row_owners.push(o);
                        key_props.push(props());
                        unique_keys.push(unique);
                    }
                }
            }
            if nth == 0 && keys.is_empty() {
                // Without a keys section the first field is the primary key (doc: Table keys). It comes before every
                // extension's key (assumption table-extension-key-order).
                added_key = true;
                keys.push(vec![0]);
                key_owners.push(oi);
                row_owners.push(oi);
                unique_keys.push(false);
                key_props.push(Vec::new());
            }
        }
        // Where an extension's key follows the added one, or the path order differs from the object order.
        let key_order_assumed = (added_key && keys.len() > 1) || !key_owners.iter().filter(|&&o| o != oi).is_sorted();
        // A Removed row's place, and so the `No.` of the keys after it, can rest on that order where the live keys do not.
        let removed_row_order_assumed =
            !removed_keys.is_empty() && (added_key || !row_owners.iter().filter(|&&o| o != oi).is_sorted());
        let key_declared_in: Vec<Option<u32>> = key_owners
            .iter()
            .enumerate()
            .map(|(i, &o)| (!(added_key && i == 0)).then_some(o as u32))
            .collect();
        // The platform's Windows Language table is no per-company table: the host computes its rows, and install code reads them with
        // no company chosen, in OnInstallAppPerDatabase, and in every company alike (install-upgrade/WlInstallWindowsLanguageTests.al:117-128).
        let host_computed_for_all_companies = self.ws.objects[oi].id.is_some_and(|id| {
            matches!(
                al_builtins::platform::virtual_table(id),
                Some(al_builtins::platform::Virtual::WindowsLanguage)
            )
        });
        let per_company = !host_computed_for_all_companies
            && !obj.properties().any(|p| {
                p.name().eq_ignore_ascii_case("DataPerCompany") && p.value_text().trim().eq_ignore_ascii_case("false")
            });
        (
            ir::Table {
                fields,
                keys,
                unique_keys,
                key_props,
                key_declared_in,
                removed_key_declared_in,
                removed_keys,
                removed_row_order_assumed,
                key_order_assumed,
                per_company,
                extensions,
                unsupported: super::shared::over_max_length_of(self.ws, oi),
            },
            key_owners,
        )
    }

    /// A FlowField's `CalcFormula` with field names resolved against the table
    /// `oi` it belongs to and object names in the file of `declared_in` (the table or table
    /// extension that wrote it). `Err` is why it cannot be calculated yet.
    pub(crate) fn lower_calc(&self, oi: usize, declared_in: usize, text: &str) -> Result<ir::CalcFormula, String> {
        use crate::calcformula::{CondValue, parse};
        let f = parse(text)?;
        // Names resolve where the field was written: its table or table extension.
        let file = self.ws.objects[declared_in].file;
        let Resolution::Found(src) = self.ws.resolve_ref(file, ObjKind::Table, &f.table_path) else {
            return Err(format!(
                "CalcFormula source: {}",
                self.ws.outside_workspace(ObjKind::Table, &f.table)
            ));
        };
        let src_fields = &self.members[src].fields;
        let src_pos = |name: &str| {
            src_fields
                .iter()
                .position(|x| x.name.eq_ignore_ascii_case(name))
                .ok_or_else(|| format!("CalcFormula field `{name}` is not in table `{}`", f.table))
        };
        let own = &self.members[oi].fields;
        let own_pos = |name: &str| {
            own.iter()
                .position(|x| x.name.eq_ignore_ascii_case(name))
                .ok_or_else(|| format!("CalcFormula refers to field `{name}`, which the table does not have"))
        };
        let field = f.field.as_deref().map(src_pos).transpose()?;
        let mut conds = Vec::new();
        let mut assumes = Vec::new();
        for c in &f.conds {
            if let CondValue::Const(raw) | CondValue::Filter(raw) = &c.value {
                assumes.extend(self.table_number_assumed(file, raw));
            }
            let pos = src_pos(&c.field)?;
            let decl = src_fields[pos].declared_in.map_or(file, |d| self.ws.objects[d].file);
            // `"ALT Status"::Active` and `Type::Item` read as the member (`shared::unqualified_member`).
            let unqualified =
                |raw: &str| super::shared::unqualified_member(raw, &src_fields[pos].ty, &src_fields[pos].name);
            let value = match &c.value {
                CondValue::Const(raw) => {
                    let raw = &unqualified(raw);
                    // `Database::"X"` names an object where the formula was written, not where the target
                    // field is declared (corpus the file header of corpus:"CDC Tests"; al-runner
                    // issue 6882). The members of an enum field are the target field's enum's.
                    let scope = if raw.contains("::") { file } else { decl };
                    ir::CalcValue::Const(self.calc_const(scope, raw, &src_fields[pos].ty)?)
                }
                CondValue::Filter(raw) => {
                    let raw = &unqualified(raw);
                    // Without quotes, `filter(@)` and `filter(<>@)` do not compile (AL0870, cases 3805 and 3806;
                    // alcodes/calc_filter_at_sign.rs reports them on a table field): never run them.
                    if crate::alcodes::calc_filter_at_sign::unquoted_at_sign(raw).is_some() {
                        return Err(format!(
                            "CalcFormula filter({}) without quotes, which BC does not compile (AL0870)",
                            raw.trim()
                        ));
                    }
                    // One quoted literal is read as the filter its content spells (corpus:"W4 CalcFields Tests"/QZ_CalcFormula_QuotedLiteralFilters
                    // QZ_CalcFormula_QuotedLiteralFilters, fixtures corpus:table:"LT QZ CF Line", corpus:table:"LT QZ CF Head"): `'<>'''''` is `<>''`,
                    // `''''''` is `''`, `'''x|y'''` the literal x|y, `'x|y'` the union, `'<>''x'''` is `<>'x'`, and `*` stays a
                    // wildcard. Ranges (`200..299`, `..199`, `400..`), `&`, `>=` and blanks around `|` read the same way, as the
                    // unquoted form does: on a Code or Text field the ranges compare as text (corpus:"W4 CalcFields Tests"/RO_CalcFormula_QuotedRangesAndUnions
                    // RO_CalcFormula_QuotedRangesAndUnions, corpus:"W4 CalcFields Tests"/RO_CalcFormula_QuotedUnion_Repro; al-runner issues 5575, 5745).
                    // A content with `<=`, a lone `=`, `<` or `>`, `@` or parentheses stays refused, but `'@'` and `'<>@'`: `@` alone
                    // and `<>@` alone, which CalcFields reads as those filters on a Code and a Text field (AtSignAloneReads.al:579,
                    // :752; al-builtins `filter_at_sign`).
                    if let Some(inner) = crate::queries::whole_literal(raw)
                        .filter(|inner| inner.contains(['|', '&', '.', '<', '>', '=', '*', '@', '(', ')', '\'']))
                    {
                        if inner != "@"
                            && inner != "<>@"
                            && inner
                                .replace("<>", "")
                                .replace(">=", "")
                                .replace("..", "")
                                .contains(['.', '<', '>', '=', '@', '(', ')'])
                        {
                            return Err(format!(
                                "CalcFormula filter {} is one quoted literal with filter operators in it: whether BC reads it as a filter is not pinned",
                                raw.trim()
                            ));
                        }
                        // `'@'` and `'<>@'` run only where the exact source shape and method are measured
                        // (`calc_formula_at_sign_measured`); the reader is narrowed in flowfields at run time because lowering
                        // cannot know which reader asks for this FlowField.
                        if inner == "@" || inner == "<>@" {
                            let field = &src_fields[pos];
                            let rt = self.field_rt(src, field);
                            if !self.calc_formula_at_sign_measured(src, field, f.method) {
                                use al_builtins::describe::Describe;
                                return Err(format!(
                                    "CalcFormula filter '{inner}' over a {} field (not measured)",
                                    rt.describe()
                                ));
                            }
                        }
                        conds.push(ir::CalcCond {
                            field: pos,
                            value: ir::CalcValue::Filter(inner),
                        });
                        continue;
                    }
                    // The empty date literal on a Date field: `filter(<> 0D)` and `filter(<>0D)` match the dated rows, `filter(0D)`
                    // the empty ones (record/flowfields/CalcFormulaDateLiteral.al:45,93-128). They read as the
                    // quoted empty text does (filter.rs, a_date_filter_reads_a_quoted_empty_text_as_the_blank_date). Other forms
                    // with `0D` in them stay refused when the filter is read.
                    let bare: String = raw.chars().filter(|c| !c.is_whitespace()).collect();
                    if matches!(src_fields[pos].ty, Ty::Date) && bare.eq_ignore_ascii_case("0D") {
                        ir::CalcValue::Filter("''".into())
                    } else if matches!(src_fields[pos].ty, Ty::Date) && bare.eq_ignore_ascii_case("<>0D") {
                        ir::CalcValue::Filter("<>''".into())
                    } else if matches!(src_fields[pos].ty, Ty::Date) && bare.eq_ignore_ascii_case("=0D") {
                        // `filter(= 0D)` and `filter(=0D)` match the empty rows as `filter(0D)` does, also when a FlowField
                        // filters on such a FlowField (fixtures corpus:table:"LT CFDate Owner",
                        // corpus:table:"LT CFDate Group"; tests corpus:"LT CFDate Literal"/EqualsEmptyDate_Rows_Result, _OnlyDatedRows_Result, _Chained_GroupOverFlowField).
                        ir::CalcValue::Filter("''".into())
                    } else {
                        ir::CalcValue::Filter(rewrite_quotes(raw))
                    }
                }
                CondValue::Field(n) => ir::CalcValue::Field(own_pos(n)?),
                CondValue::UpperLimit(n) => ir::CalcValue::UpperLimit(own_pos(n)?),
                CondValue::FieldFilter(n) => ir::CalcValue::FieldFilter(own_pos(n)?),
            };
            conds.push(ir::CalcCond { field: pos, value });
        }
        // Two conditions on one source field: only a link replaced by a
        // field(filter()) on the same field is pinned (corpus:"CFF Tests"/Record_CalcFields_FieldFilter_OnASourceFieldAlreadyLinked_ReplacesTheLink); anything
        // else is refused rather than guessed.
        for (i, c) in conds.iter().enumerate() {
            for d in &conds[i + 1..] {
                let replaces = matches!(
                    (&c.value, &d.value),
                    (ir::CalcValue::Field(_), ir::CalcValue::FieldFilter(_))
                        | (ir::CalcValue::FieldFilter(_), ir::CalcValue::Field(_))
                );
                if c.field == d.field && !replaces {
                    return Err(format!(
                        "CalcFormula has two conditions on the same source field `{}` (their combination is not pinned yet)",
                        src_fields[c.field].name
                    ));
                }
            }
        }
        Ok(ir::CalcFormula {
            method: f.method,
            negate: f.negate,
            table: src,
            field,
            conds,
            assumes,
        })
    }

    /// A `const(..)` value as a constant of the source field's type.
    pub(crate) fn calc_const(&self, file: usize, raw: &str, ty: &Ty) -> Result<ir::Const, String> {
        calc_const(self.ws, self.members, file, raw, ty)
    }
}

/// Whether a `filter(...)` or `const(...)` text of a TableRelation with a `"`-quoted member has a pinned form: on an Enum
/// or Option field, terms joined by `|`, each a plain member name or a quoted one, or `<>` and one quoted member
/// (corpus:table:"LT TQ Src"), and the ranges and `&` forms below.
/// Whether the filter(...) text of an arm's if (...) condition that quotes a member with `"` is a pinned form: on an Option
/// field, two `<>` terms joined by `&`, one quoted and one plain (`filter(<> "B C" & <> D)`), and members joined by `|`, quoted
/// or plain, the quoted blank member included (`filter(" " | A)`): record/table-relation/TableRelationQuotes.al:76-123
/// (table 87157), QP_Arms_* and QP_BlankOr_* (corpus bump 46).
fn quoted_condition_text_pinned(text: &str, ty: &Ty) -> bool {
    if !matches!(ty, Ty::Option(_)) {
        return false;
    }
    let quoted = |t: &str| t.len() >= 2 && t.starts_with('"') && t.ends_with('"') && !t[1..t.len() - 1].contains('"');
    let plain = |t: &str| !t.is_empty() && t.chars().all(|c| c.is_alphanumeric() || c == '_');
    if text.contains('&') {
        let terms: Option<Vec<&str>> = text
            .split('&')
            .map(|p| p.trim().strip_prefix("<>").map(str::trim))
            .collect();
        return terms.is_some_and(|ts| {
            ts.len() == 2
                && ts.iter().filter(|t| quoted(t)).count() == 1
                && ts
                    .iter()
                    .all(|t| (quoted(t) && !t[1..t.len() - 1].trim().is_empty()) || plain(t))
        });
    }
    let terms: Vec<&str> = text.split('|').map(str::trim).collect();
    (terms.len() >= 2 && terms.iter().all(|t| quoted(t) || plain(t))) || y76_quoted_form(text, ty, Y76_ARM_FORMS)
}

/// The quoted forms writer Y76 measured on an Enum and an Option field (record/table-relation/TableRelationQuotes.al:126-199,
/// Y76_* tests :734-1066), each as the shape of its terms: `Q` a member quoted with `"`, `B` the quoted blank member `" "` (an
/// Option whose first member is blank), `P` a plain member, joined as written. `E`/`O` say on which field type.
const Y76_WHERE_FORMS: &[(&str, &str)] = &[
    ("EO", "..Q"),
    ("EO", "Q..Q="),
    ("EO", "<>P&<>Q&<>P"),
    ("E", "Q|P.."),
    ("O", "Q.."),
    ("O", "B"),
    ("O", "B|P"),
    ("O", "<>B"),
    ("O", "B..P"),
    ("O", "B..Q"),
];

/// The forms of an arm's if (...) condition writer Y76 measured on an Option field whose first member is blank
/// (corpus:table:"LT Y76 TQ Blank Src").
const Y76_ARM_FORMS: &[(&str, &str)] = &[("O", "<>B"), ("O", "..Q"), ("O", "Q.."), ("O", "B..Q")];

/// Whether `text` on a field of type `ty` has one of `forms` (see [`Y76_WHERE_FORMS`]). `Q..Q=` is a range whose two quoted bounds
/// are the same member.
fn y76_quoted_form(text: &str, ty: &Ty, forms: &[(&str, &str)]) -> bool {
    let kind = match ty {
        Ty::Enum(_) => 'E',
        Ty::Option(members) if members.first().is_some_and(|m| m.trim().is_empty()) || !text.contains("\" \"") => 'O',
        _ => return false,
    };
    // The shape: each quoted member becomes Q (B when blank), each plain word P, blanks dropped.
    let mut shape = String::new();
    let mut quoted_members = Vec::new();
    let mut rest = text.trim();
    while let Some(c) = rest.chars().next() {
        if c == '"' {
            let Some(end) = rest[1..].find('"') else {
                return false;
            };
            let member = &rest[1..1 + end];
            shape.push(if member.trim().is_empty() { 'B' } else { 'Q' });
            quoted_members.push(member);
            rest = &rest[end + 2..];
        } else if c.is_alphanumeric() || c == '_' {
            let end = rest
                .find(|ch: char| !(ch.is_alphanumeric() || ch == '_'))
                .unwrap_or(rest.len());
            shape.push('P');
            rest = &rest[end..];
        } else if c.is_whitespace() {
            rest = &rest[c.len_utf8()..];
        } else if "|&<>.".contains(c) {
            shape.push(c);
            rest = &rest[1..];
        } else {
            return false;
        }
    }
    let same_bounds = quoted_members.len() == 2 && quoted_members[0] == quoted_members[1];
    forms.iter().any(|(kinds, form)| {
        kinds.contains(kind)
            && match form.strip_suffix('=') {
                Some(f) => same_bounds && shape == f,
                None => shape == *form,
            }
    })
}

fn quoted_relation_text_pinned(text: &str, ty: &Ty) -> bool {
    if !matches!(ty, Ty::Enum(_) | Ty::Option(_)) {
        return false;
    }
    // A quoted blank member (`" "`) is not among the pinned forms.
    let quoted = |t: &str| {
        t.len() >= 2
            && t.starts_with('"')
            && t.ends_with('"')
            && !t[1..t.len() - 1].contains('"')
            && !t[1..t.len() - 1].trim().is_empty()
    };
    let plain = |t: &str| !t.is_empty() && t.chars().all(|c| c.is_alphanumeric() || c == '_');
    // A range with one quoted and one plain bound (`A .. "B C"`, `"B C" .. D`, on an Enum and an Option field), and a quoted
    // lower bound with no upper one on an Enum field (`"B C" ..`): TableRelationQuotes.al:279-363, :383-397 (corpus bump 45).
    if y76_quoted_form(text, ty, Y76_WHERE_FORMS) {
        return true;
    }
    if let Some((l, r)) = text.split_once("..") {
        let (l, r) = (l.trim(), r.trim());
        if r.is_empty() {
            return quoted(l) && matches!(ty, Ty::Enum(_));
        }
        return (quoted(l) && plain(r)) || (plain(l) && quoted(r));
    }
    // Two `<>` terms joined by `&`, one quoted and one plain (`<> A & <> "B C"` on an Enum field, `<> "B C" & <> D` on an
    // Option field): TableRelationQuotes.al:313-329, :365-381 (corpus bump 45).
    if text.contains('&') {
        let terms: Option<Vec<&str>> = text
            .split('&')
            .map(|p| p.trim().strip_prefix("<>").map(str::trim))
            .collect();
        return terms.is_some_and(|ts| {
            ts.len() == 2 && ts.iter().filter(|t| quoted(t)).count() == 1 && ts.iter().all(|t| quoted(t) || plain(t))
        });
    }
    if let Some(rest) = text.trim().strip_prefix("<>") {
        return quoted(rest.trim());
    }
    text.split('|').map(str::trim).all(|t| quoted(t) || plain(t))
}

/// An Option field's `InitValue` written as a number: `Some(init)` when the text is a number, else `None` (the
/// member is named). The member at that ordinal (Windows BC 29.0 probe, corpus branch winprobe-wc6,
/// tests/wc6-probe/ContosoProbe.al, cu 61320 CS_OptionInitValueOrdinal; the runtime marks assumption
/// option-init-value-ordinal when no member has that name, `TableFacts::ordinal_init` in al-vm). A number past the
/// last member, and a number that names a member at another ordinal (name or ordinal: not pinned), stay unresolved,
/// so Init refuses.
pub(crate) fn option_init_ordinal(text: &str, members: &[String]) -> Option<Option<ir::Const>> {
    let t = text.trim().trim_matches('"').trim();
    let n: usize = t.parse().ok()?;
    // A member named by these digits wins over the ordinal, quoted or bare (al-runner issue 6859; corpus
    // corpus:"LT R6859 Numeric Init", Windows BC 27.5).
    let named = members.iter().position(|m| m.trim().eq_ignore_ascii_case(t));
    Some(match named {
        Some(p) => Some(ir::Const::Option(p as i32, members.to_vec())),
        None if n < members.len() => Some(ir::Const::Option(n as i32, members.to_vec())),
        None => None,
    })
}

/// The CaptionClass and AutoFormatExpression settings of one table or table extension (`field_exprs`).
#[derive(Default)]
struct FieldExprs {
    /// `pages::field_caption_class_routines`.
    caption_routines: Vec<(String, String, String)>,
    /// `pages::field_caption_class_settings`.
    caption_settings: Vec<String>,
    /// `pages::field_auto_format_routines`.
    format_routines: Vec<(String, String, String)>,
    /// The field names of the `field` sections and `modify` blocks that set `AutoFormatExpression`, once per section.
    format_settings: Vec<String>,
}

/// `FieldExprs` by object index.
type FieldExprsByObject = std::collections::HashMap<usize, FieldExprs>;

/// `text` split at each `|` outside a quoted literal (`'X|Y'` stays one part).
fn split_unquoted_bars(text: &str) -> Vec<&str> {
    let mut parts = Vec::new();
    let (mut start, mut quoted) = (0, false);
    for (i, ch) in text.char_indices() {
        match ch {
            '\'' => quoted = !quoted,
            '|' if !quoted => {
                parts.push(&text[start..i]);
                start = i + 1;
            }
            _ => {}
        }
    }
    parts.push(&text[start..]);
    parts
}

/// The member of `Field::Member` when `Field` is the condition's own field `name` (quotes ignored) and the member is a
/// single name; `None` for any other text.
fn field_qualified_member(raw: &str, name: &str) -> Option<String> {
    let (qualifier, member) = raw.trim().split_once("::")?;
    let member = member.trim().trim_matches('"').trim();
    let single = !member.is_empty() && !member.contains(['|', '&', '<', '>', '=', '.', '*', '(', ')', ':', '\'']);
    (single
        && qualifier
            .trim()
            .trim_matches('"')
            .eq_ignore_ascii_case(name.trim().trim_matches('"')))
    .then(|| member.to_string())
}

/// `const(" ")` on an Option field `ty` names its blank member: `Some` of that member's position, `Some(None)` when the Option has
/// none (BC refuses that relation, AL0383); `None` for any other condition. The arm is pinned only for a blank FIRST member
/// (OptionMembers = " ",A: corpus:"LT TR Arms", the arm of the blank member and of A).
fn blank_const_member(ty: &Ty, value: &str) -> Option<Option<usize>> {
    match ty {
        Ty::Option(members) if value.trim().trim_matches('"').trim().is_empty() => {
            Some(members.iter().position(|m| m.trim().is_empty()))
        }
        _ => None,
    }
}
