//! List and Dictionary methods. The corpus pins the error of `List.Get` outside the list and of
//! `Dictionary.Get` of a missing key; the other out-of-range indexes and `Dictionary.Add` of an
//! existing key raise Unsupported.
//!
//! A search (`Contains`, `IndexOf`, `Remove`, a Dictionary key) refuses when `ops::compare` refuses
//! (`eq`). A List of a JSON type compares by content where the corpus measures it (`json::list_search_equal`),
//! a List of an XML node type by node (`xml::list_search_equal`).

use crate::assumptions::{Assumption, assume};
use crate::describe::Describe;
use crate::native::{Ctx, NativeFn, Signal};
use crate::ops::compare;
use crate::value::Value;
use std::cell::RefCell;
use std::cmp::Ordering;
use std::rc::Rc;

/// The items of a List: a `Vec<Value>` that counts the times it was borrowed mutably, so that a `foreach` over it notices
/// a change (corpus:"LT ClT Ref Semantics"/Foreach_ListAddWhileIterating, ...).
#[derive(Debug, Clone, Default)]
pub struct ListVec {
    items: Vec<Value>,
    pub version: u64,
    /// The list `Enum.Ordinals()` and `Enum.Names()` answer: every change raises NotSupportedOperation
    /// (corpus:"LT CS Collections"/EnumOrdinals_Mutations, EnumNames_Mutations).
    pub read_only: bool,
    /// The mutator calls that changed nothing and `collections::with_list_checked` counts, for [`ListVec::changed_since`].
    pub unchanged_calls: u32,
}

impl ListVec {
    /// What a `foreach` keeps of the list it walks.
    pub fn stamp(&self) -> i64 {
        (i64::from(self.unchanged_calls) << 32) | i64::from(self.version as u32)
    }

    /// Whether the items changed since `stamp`, which ends a `foreach`. A call that changed nothing (it raised, answered
    /// false or had nothing to add or remove) does not count.
    pub fn changed_since(&self, stamp: i64) -> bool {
        if self.version as u32 != stamp as u32 {
            return true;
        }
        if self.stamp() != stamp {
            crate::assumptions::assume(crate::assumptions::Assumption::ListCallThatChangedNothing);
        }
        false
    }
}

impl From<Vec<Value>> for ListVec {
    fn from(items: Vec<Value>) -> Self {
        ListVec {
            items,
            version: 0,
            read_only: false,
            unchanged_calls: 0,
        }
    }
}

impl FromIterator<Value> for ListVec {
    fn from_iter<I: IntoIterator<Item = Value>>(iter: I) -> Self {
        ListVec::from(iter.into_iter().collect::<Vec<_>>())
    }
}

impl std::ops::Deref for ListVec {
    type Target = Vec<Value>;
    fn deref(&self) -> &Vec<Value> {
        &self.items
    }
}

impl std::ops::DerefMut for ListVec {
    fn deref_mut(&mut self) -> &mut Vec<Value> {
        self.version += 1;
        &mut self.items
    }
}

pub const REGISTRY: &[(&str, NativeFn)] = &[
    ("List.Add#1", |_, r, a| {
        with_list(r, |l| {
            l.push(kept(&a[0]));
            Ok(Value::Null)
        })
    }),
    ("List.AddRange#1", |_, r, a| {
        refuse_read_only(&r, "List.AddRange")?;
        with_list(r, |l| {
            l.extend(a.iter().map(kept));
            Ok(Value::Null)
        })
    }),
    // `AddRange` of elements on a List of interfaces (al-sema `lower/interface_read.rs` picks it): element by element,
    // raising at the first unset one (corpus-pr3163:"LT UNI Uses Tests").
    ("List.AddRangeInterfaces#1", |_, r, a| {
        refuse_read_only(&r, "List.AddRange")?;
        with_list(r, |l| {
            let unset = a.iter().position(|v| matches!(v, Value::Null));
            l.extend(a[..unset.unwrap_or(a.len())].iter().map(kept));
            if unset.is_some() {
                assume(Assumption::UnassignedInterfaceRead);
                return crate::native::raise("Interface not initialized", "InvalidOperation");
            }
            Ok(Value::Null)
        })
    }),
    ("List.AddRange#2", |_, r, a| {
        refuse_read_only(&r, "List.AddRange")?;
        let items = list_items(&a[0])?;
        with_list(r, |l| {
            if !items.is_empty() {
                l.extend(items);
            }
            Ok(Value::Null)
        })
    }),
    ("List.Contains#1", |_, r, a| {
        read_list(r, |l| {
            refuse_unmeasured_search(l, &a[0], "Contains")?;
            Ok(Value::Boolean(position_checked(l, &a[0], "Contains")?.is_some()))
        })
    }),
    ("List.Count#1", |_, r, _| {
        read_list(r, |l| Ok(Value::Integer(l.len() as i32)))
    }),
    ("List.Get#1", |_, r, a| {
        let i = index(&a[0])?;
        // GetLastErrorText(true) of this site: the text for an error without a privacy classification
        // (corpus:"ERR LastErr Codes Test"/ArgumentOutOfRange_ExcludeFlag). The `Get(Index, var Value)` form is not measured.
        crate::native::with_origin(
            read_list(r, |l| l.get(i).cloned().map_or_else(list_get_error, Ok)),
            not_classified(),
        )
    }),
    ("List.Get#2", |c, r, a| {
        // An index below 1 answers false like one past the end (corpus:"LT ClT List Int"/Int_AddCountGet `get 0 ret`).
        let got = match &a[0] {
            Value::Integer(n) if *n < 1 && c.ret_used() => None,
            other => {
                let i = index(other)?;
                read_list(r, |l| Ok(l.get(i).cloned()))?
            }
        };
        match got {
            Some(v) => {
                a[1] = v;
                Ok(Value::Boolean(true))
            }
            None if c.ret_used() => {
                // Past the end the list error is left as the last error, and GetLastErrorText(true) gives the text for an
                // error without a privacy classification (corpus:"ERR LastErr Codes Test" ListSites_ExcludeFlag
                // `listgetvar`; corpus pull request 1327). An index below 1 is not measured for the last error.
                if !matches!(&a[0], Value::Integer(n) if *n < 1)
                    && let Err(Signal::Error(e)) = crate::native::with_origin(list_get_error::<()>(), not_classified())
                {
                    c.set_last_error(*e);
                }
                Ok(Value::Boolean(false))
            }
            None => list_get_error(),
        }
    }),
    ("List.IndexOf#1", |_, r, a| {
        read_list(r, |l| {
            refuse_unmeasured_search(l, &a[0], "IndexOf")?;
            Ok(Value::Integer(
                position_checked(l, &a[0], "IndexOf")?.map_or(0, |p| p as i32 + 1),
            ))
        })
    }),
    ("List.LastIndexOf#1", |_, r, a| {
        if matches!(a[0], Value::Dictionary(_)) {
            return Err(Signal::Unsupported(
                "List.LastIndexOf of a Dictionary (not pinned)".into(),
            ));
        }
        read_list(r, |l| {
            refuse_unmeasured_search(l, &a[0], "LastIndexOf")?;
            let mut at = 0;
            for (i, x) in l.iter().enumerate().rev() {
                if search_eq(x, &a[0], "LastIndexOf")? {
                    at = i as i32 + 1;
                    break;
                }
            }
            Ok(Value::Integer(at))
        })
    }),
    ("List.Insert#1", |c, r, a| {
        let read_only = is_read_only(&r);
        let fits = index(&a[0]).ok().map(|i| move |len| i <= len);
        let done = with_list_checked(r, fits, read_only_error, |l| {
            let i = index(&a[0])?;
            if i > l.len() {
                return out_of_range();
            }
            l.insert(i, kept(&a[1]));
            Ok(Value::Boolean(true))
        });
        read_only_false_when_used(c, read_only, done)
    }),
    ("List.Remove#1", |c, r, a| {
        let dictionary = matches!(a[0], Value::Dictionary(_));
        with_list(r, |l| {
            // The statement on a list of XML values: only the open probe has it (*_Remove_Statement).
            if !c.ret_used() && crate::xml::is_searched_type(&a[0]) {
                assume(Assumption::ListSearchXml);
            }
            refuse_unmeasured_search(l, &a[0], "Remove")?;
            // A Dictionary is found by identity, any other one cannot be compared (corpus:"LT CS Collections"/DictionaryList_ContainsAndIndexOf).
            let at = if dictionary {
                position_checked(l, &a[0], "Remove")?
            } else {
                position(l, &a[0], "Remove")?
            };
            Ok(Value::Boolean(match at {
                Some(p) => {
                    l.remove(p);
                    true
                }
                None => false,
            }))
        })
    }),
    // With the result used a bad index or range answers false and removes nothing (corpus:"LT ClT List Int"/Int_Remove
    // `removeat 10 ret`, Int_RemoveRange `removerange 4,3`); the statement form raises.
    ("List.RemoveAt#1", |c, r, a| {
        let read_only = is_read_only(&r);
        let fits = index(&a[0]).ok().map(|i| move |len| i < len);
        let done = with_list_checked(r, fits, read_only_error, |l| {
            let i = index(&a[0])?;
            if i >= l.len() {
                // GetLastErrorText(true): the text for an error without a privacy classification
                // (corpus:"ERR LastErr Codes Test" ListSites_ExcludeFlag `listremoveat_true`; corpus pull
                // request 1327).
                return crate::native::with_origin(out_of_range(), not_classified());
            }
            l.remove(i);
            Ok(Value::Boolean(true))
        });
        false_when_used(c.ret_used(), read_only_false_when_used(c, read_only, done))
    }),
    ("List.RemoveRange#1", |c, r, a| {
        let read_only = is_read_only(&r);
        let range = index(&a[0]).ok().zip(count(&a[1]).ok());
        let fits = range.map(|(i, n)| move |len| i + n <= len);
        let done = with_list_checked(r, fits, read_only_error, |l| {
            let i = index(&a[0])?;
            let n = count(&a[1])?;
            if i + n > l.len() {
                return range_past_end();
            }
            if n > 0 {
                l.drain(i..i + n);
            }
            Ok(Value::Boolean(true))
        });
        false_when_used(c.ret_used(), read_only_false_when_used(c, read_only, done))
    }),
    ("List.Reverse#1", |_, r, _| {
        with_list(r, |l| {
            l.reverse();
            Ok(Value::Null)
        })
    }),
    ("List.Set#1", |c, r, a| {
        let read_only = is_read_only(&r);
        let fits = index(&a[0]).ok().map(|i| move |len| i < len);
        let done = with_list_checked(r, fits, read_only_error, |l| {
            let i = index(&a[0])?;
            if i >= l.len() {
                // GetLastErrorText(true): the text for an error without a privacy classification
                // (corpus:"ERR LastErr Codes Test" ListSites_ExcludeFlag `listset_true`; corpus pull request 1327).
                return crate::native::with_origin(out_of_range(), not_classified());
            }
            l[i] = kept(&a[1]);
            Ok(Value::Boolean(true))
        });
        read_only_false_when_used(c, read_only, done)
    }),
    ("List.GetRange#1", |_, r, a| {
        let i = index(&a[0])?;
        let n = count(&a[1])?;
        read_list(r, |l| {
            if i + n > l.len() {
                return range_past_end();
            }
            Ok(Value::List(Rc::new(RefCell::new(l[i..i + n].to_vec().into()))))
        })
    }),
    // `Set(Index, NewValue, var OldValue)`: the item is replaced and OldValue gets what it held; an index outside the list
    // raises ArgumentOutOfRange and leaves OldValue (corpus:"LT P107 Collections"/P107_ListSetOld,
    // P107_ListSetOld; corpus:"LT P107 Collections"/P107_ListSetOldInteger, P107_ListSetOldInteger). The Boolean result is
    // pinned for no list; a read-only list answers false (`read_only_false_when_used`).
    ("List.Set#2", |c, r, a| {
        let read_only = is_read_only(&r);
        if !read_only {
            refuse_result(c.ret_used(), "List.Set(Index, NewValue, var OldValue)")?;
        }
        let new = kept(&a[1]);
        let fits = index(&a[0]).ok().map(|i| move |len| i < len);
        // A read-only list checks the index first here, unlike the other changes.
        let done = with_list_checked(r, fits, out_of_range, |l| {
            let i = index(&a[0])?;
            if i >= l.len() {
                return out_of_range();
            }
            Ok(std::mem::replace(&mut l[i], new))
        });
        match done {
            Ok(old) => {
                a[2] = old;
                Ok(Value::Null)
            }
            Err(e) => read_only_false_when_used(c, read_only, Err(e)),
        }
    }),
    // `GetRange(Index, Count, var Result)`: Result holds the items and nothing else, also when it is the list itself; the
    // errors are those of the other form, and an error leaves Result (corpus:"LT P107 Collections"/P107_ListGetRangeVar, P107_ListGetRangeVar; corpus:"LT P107 Collections"/P107_ListGetRangeVarSelf,
    // P107_ListGetRangeVarSelf). A range of no items that starts past the end, and the Boolean result, are not pinned.
    ("List.GetRange#2", |c, r, a| {
        refuse_result(c.ret_used(), "List.GetRange(Index, Count, var Result)")?;
        let i = index(&a[0])?;
        let n = count(&a[1])?;
        let items = read_list(r, |l| {
            if i + n > l.len() {
                return range_past_end();
            }
            if n == 0 && i >= l.len() && i > 0 {
                return Err(Signal::Unsupported(
                    "List.GetRange of no items from an index past the end (not pinned)".into(),
                ));
            }
            Ok(l[i..i + n].to_vec())
        })?;
        a[2] = Value::List(Rc::new(RefCell::new(items.into())));
        Ok(Value::Null)
    }),
    ("Dictionary.Add#1", |c, r, a| {
        let ret_used = c.ret_used();
        with_dict(r, |d| {
            if find_key(d, &a[0], "Add")?.is_some() {
                return if ret_used {
                    Ok(Value::Boolean(false))
                } else {
                    // GetLastErrorText(true) leaves the text (corpus:"ERR LastErr Codes Test"/Dictionary_ExcludeFlag).
                    crate::native::with_origin(
                        error_code("An item with the same key has already been added.", "Argument"),
                        crate::native::ErrorOrigin::SameText,
                    )
                };
            }
            dict_insert(d, a[0].clone(), kept(&a[1]));
            Ok(Value::Boolean(true))
        })
    }),
    ("Dictionary.ContainsKey#1", |_, r, a| {
        with_dict(r, |d| Ok(Value::Boolean(find_key(d, &a[0], "ContainsKey")?.is_some())))
    }),
    ("Dictionary.Count#1", |_, r, _| {
        with_dict(r, |d| Ok(Value::Integer(live(d).count() as i32)))
    }),
    ("Dictionary.Get#1", |_, r, a| {
        with_dict(r, |d| {
            find_key(d, &a[0], "Get")?.map(|i| d[i].1.clone()).map_or_else(
                // GetLastErrorText(true): corpus:"ERR LastErr Codes Test"/Dictionary_ExcludeFlag. The `Get(Key, var Value)` form is not measured.
                || crate::native::with_origin(key_not_found(), not_classified()),
                Ok,
            )
        })
    }),
    ("Dictionary.Get#2", |c, r, a| {
        let got = with_dict(r, |d| Ok(find_key(d, &a[0], "Get")?.map(|i| d[i].1.clone())))?;
        match got {
            Some(v) => {
                a[1] = v;
                Ok(Value::Boolean(true))
            }
            None if c.ret_used() => Ok(Value::Boolean(false)),
            None => key_not_found(),
        }
    }),
    ("Dictionary.Keys#1", |_, r, _| {
        with_dict(r, |d| {
            Ok(Value::List(Rc::new(RefCell::new(
                live(d).map(|(_, (k, _))| k.clone()).collect(),
            ))))
        })
    }),
    ("Dictionary.Values#1", |_, r, _| {
        with_dict(r, |d| {
            Ok(Value::List(Rc::new(RefCell::new(
                live(d).map(|(_, (_, v))| v.clone()).collect(),
            ))))
        })
    }),
    ("Dictionary.Remove#1", |_, r, a| {
        with_dict(r, |d| {
            let found = find_key(d, &a[0], "Remove")?;
            Ok(Value::Boolean(match found {
                Some(p) => {
                    // The slot is freed, not closed up: a key added next takes the slot freed last (.NET Dictionary; collections/
                    // corpus:"LT ClT Dict Basic"/Dict_SetRemove, `keys after re-add` [a,b,c] after removing b and adding b again).
                    let seq = d.iter().filter_map(tombstone).max().unwrap_or(0) + 1;
                    d[p] = (Value::Null, Value::Integer(seq));
                    true
                }
                None => false,
            }))
        })
    }),
    ("Dictionary.Set#1", |_, r, a| {
        with_dict(r, |d| {
            match find_key(d, &a[0], "Set")? {
                Some(i) => d[i].1 = kept(&a[1]),
                None => dict_insert(d, a[0].clone(), kept(&a[1])),
            }
            Ok(Value::Null)
        })
    }),
    // `Set(Key, Value, var OldValue)`: an existing key gets the value and OldValue what it held; a missing key is added and
    // OldValue is left (corpus:"LT P107 Collections"/P107_DictionarySetOld, P107_DictionarySetOld; corpus:"LT P107 Collections"/P107_DictionarySetOldText, P107_DictionarySetOldText). The Boolean result
    // is not pinned.
    ("Dictionary.Set#2", |c, r, a| {
        refuse_result(c.ret_used(), "Dictionary.Set(Key, Value, var OldValue)")?;
        let old = with_dict(r, |d| {
            Ok(match find_key(d, &a[0], "Set")? {
                Some(i) => Some(std::mem::replace(&mut d[i].1, kept(&a[1]))),
                None => {
                    dict_insert(d, a[0].clone(), kept(&a[1]));
                    None
                }
            })
        })?;
        if let Some(old) = old {
            a[2] = old;
        }
        Ok(Value::Null)
    }),
];

/// Refuses a use of the Boolean result of `what`, which no corpus test pins.
fn refuse_result(ret_used: bool, what: &str) -> Result<(), Signal> {
    if ret_used {
        return Err(Signal::unsupported(format!("the result of {what} (not pinned)")));
    }
    Ok(())
}

/// A freed slot of a dictionary: a null key and the sequence number of the removal (the free list of a .NET Dictionary is last in,
/// first out).
fn tombstone(e: &(Value, Value)) -> Option<i32> {
    match e {
        (Value::Null, Value::Integer(n)) => Some(*n),
        _ => None,
    }
}

/// The entries that are in the dictionary, with their slots.
fn live(d: &[(Value, Value)]) -> impl Iterator<Item = (usize, &(Value, Value))> {
    d.iter().enumerate().filter(|(_, e)| tombstone(e).is_none())
}

/// The slot of the live entry whose key equals `key`. A key of a type whose comparison no corpus case measures
/// ([`unmeasured_compare`]) refuses when it is compared with an entry (al-runner issue 8173); an empty dictionary compares
/// nothing.
fn find_key(d: &[(Value, Value)], key: &Value, member: &str) -> Result<Option<usize>, Signal> {
    let key_kind = unmeasured_compare(key);
    for (i, (k, _)) in live(d) {
        if let Some(kind) = key_kind.or_else(|| unmeasured_compare(k)) {
            return Err(Signal::unsupported(format!(
                "Dictionary.{member} with a key of {kind}: how BC compares them is not measured"
            )));
        }
        if eq(k, key)? {
            return Ok(Some(i));
        }
    }
    Ok(None)
}

/// The value a List or a Dictionary keeps of `v`: its own copy of a plain value, the same object of a handle.
fn kept(v: &Value) -> Value {
    crate::xml::note_collected(v);
    v.clone()
}

/// A new entry goes into the slot freed last, else after the last one.
fn dict_insert(d: &mut Vec<(Value, Value)>, k: Value, v: Value) {
    let free = d
        .iter()
        .enumerate()
        .filter_map(|(i, e)| tombstone(e).map(|n| (n, i)))
        .max()
        .map(|(_, i)| i);
    match free {
        Some(i) => d[i] = (k, v),
        None => d.push((k, v)),
    }
}

/// `Contains`, `IndexOf`, `LastIndexOf` and `Remove` refuse when the searched value or an element of the list is of a type
/// whose comparison no corpus case measures ([`unmeasured_compare`]). A JSON type and the XML node types are not refused
/// here: `search_eq` compares each element and refuses a pair in no cell. An empty list compares nothing: JSON answers as
/// before, XML where the probe measures it (`xml::empty_list_search`).
/// A list holds values of one AL type (a list of Variant does not compile: must-not-compile/cases/2770-list-of-variant.al:1,
/// 1747-collection-of-variant.al:1; an XmlElement searched in a List of XmlNode does not either), so the searched value
/// and the first element decide.
fn refuse_unmeasured_search(l: &[Value], v: &Value, member: &str) -> Result<(), Signal> {
    if is_json(v) {
        return Ok(());
    }
    if l.is_empty() && crate::xml::empty_list_search(v) {
        assume(Assumption::ListSearchXml);
        return Ok(());
    }
    if !l.is_empty() && crate::xml::is_searched_type(v) {
        return Ok(());
    }
    let kind = match l.first() {
        None if is_xml_handle(v) => unmeasured_compare(v),
        None => None,
        Some(e) => unmeasured_compare(v).or_else(|| unmeasured_compare(e)),
    };
    match kind {
        Some(kind) => Err(unmeasured_search(kind, member)),
        None => Ok(()),
    }
}

fn unmeasured_search(kind: &str, member: &str) -> Signal {
    Signal::unsupported(format!(
        "List.{member} on a list of {kind}: how BC compares them is not measured"
    ))
}

/// A value of one of the four JSON types.
fn is_json(v: &Value) -> bool {
    use crate::library_kind::LibraryKind as K;
    matches!(
        v,
        Value::Library(K::JsonObject | K::JsonArray | K::JsonValue | K::JsonToken, _)
    )
}

/// Whether the element `x` equals the searched `v` for `List.{member}`. Two XML values are equal when they are the same node
/// (`xml::list_search_equal`, corpus:"COL List Search Xml" and assumption `list-search-xml`). Two JSON values compare by content
/// (`json::list_search_equal`, corpus:"List Json Search", corpus:"List Json Search Neighbors"; assumption `list-search-json`
/// for an answer that skipped a value no cell searches); a pair in no cell refuses. Any other value: `eq`.
fn search_eq(x: &Value, v: &Value, member: &str) -> Result<bool, Signal> {
    if crate::xml::is_searched_type(v) {
        use crate::xml::SearchEq;
        return match crate::xml::list_search_equal(x, v) {
            SearchEq::Assumed(equal) => {
                assume(Assumption::ListSearchXml);
                Ok(equal)
            }
            SearchEq::AssumedError(e) => {
                assume(Assumption::ListSearchXml);
                Err(e)
            }
            SearchEq::Refused(why) => Err(Signal::unsupported(format!(
                "List.{member} on a list of XML handles: {why}"
            ))),
        };
    }
    if !is_json(v) {
        return eq(x, v);
    }
    match crate::json::list_search_equal(x, v)? {
        Some(answer) => {
            if answer.assumed {
                assume(Assumption::ListSearchJson);
            }
            Ok(answer.equal)
        }
        None => Err(unmeasured_search(
            unmeasured_compare(v).unwrap_or("JSON values"),
            member,
        )),
    }
}

/// The kinds of value whose comparison no corpus case measures as a Dictionary key, or as a List element unless
/// [`search_eq`] owns the type, named for the refusal, where `eq` would answer "not equal": an XML handle and a JSON value of any of the four types (issue 8173; an object, array, value or
/// token against itself; probe P2 in docs/probes-needed.md).
fn unmeasured_compare(v: &Value) -> Option<&'static str> {
    use crate::library_kind::LibraryKind as K;
    if is_xml_handle(v) {
        return Some("XML handles");
    }
    match v {
        Value::Library(K::JsonToken, _) => Some("JsonToken values"),
        Value::Library(K::JsonObject, _) => Some("JsonObject values"),
        Value::Library(K::JsonArray, _) => Some("JsonArray values"),
        Value::Library(K::JsonValue, _) => Some("JsonValue values"),
        _ => None,
    }
}

/// A value of an XML handle type: a node or document, a node list, an attribute collection, a name table or a namespace
/// manager, assigned or not. `XmlReadOptions` and `XmlWriteOptions` are not handles.
fn is_xml_handle(v: &Value) -> bool {
    use crate::library_kind::LibraryKind as K;
    match v {
        Value::Library(k, _) => matches!(
            k,
            K::XmlAttribute
                | K::XmlAttributeCollection
                | K::XmlCData
                | K::XmlComment
                | K::XmlDeclaration
                | K::XmlDocument
                | K::XmlDocumentType
                | K::XmlElement
                | K::XmlNamespaceManager
                | K::XmlNameTable
                | K::XmlNode
                | K::XmlNodeList
                | K::XmlProcessingInstruction
                | K::XmlText
        ),
        _ => false,
    }
}

/// Whether `a` equals `b` for a search of a List or a Dictionary. Every comparison `compare` refuses refuses the search:
/// a SQL counter value (al-runner issue 7859), a placeholder's size, a value of an unknown column, a marked text, and two
/// values of a kind `compare` cannot order (two ModuleInfo, ErrorInfo or SecretText values). Answering "not equal" there
/// would be a guess. A comparison that fails with an AL error counts as not equal, as before.
fn eq(a: &Value, b: &Value) -> Result<bool, Signal> {
    match compare(a, b) {
        Ok(o) => Ok(o == Ordering::Equal),
        Err(refusal @ Signal::Unsupported(_)) => Err(refusal),
        Err(_) => Ok(false),
    }
}

/// The error of a search in a List of interfaces or codeunits, naming the `handle` type of its elements (also raised at
/// the search value, `Interface.Searched#1`, `Interface.Removed#1` and `Codeunit.Searched#1`).
pub(crate) fn list_search_not_supported<T>(handle: &str) -> Result<T, Signal> {
    crate::native::interface_use(error_code(
        &format!("The function is not supported on lists of type 'Microsoft.Dynamics.Nav.Runtime.{handle}'."),
        "NotSupportedOperation",
    ))
}

/// `Contains` and `IndexOf`: a list of interfaces does not support them, and two lists are the same list or cannot be compared
/// (corpus:"LT ClT List Complex"/Interface_List `af33`, `af35`, Nested_ListOfList, Nested_ListOfListEquality).
fn position_checked(l: &[Value], v: &Value, member: &str) -> Result<Option<usize>, Signal> {
    if matches!(v, Value::Codeunit(_)) {
        // A codeunit variable searched in a List of interfaces; a List of codeunits raises at the search value
        // (corpus-pr3226:"TAE Codeunit Search Tests"/Interfaces_Contains_Alone).
        return list_search_not_supported("NavInterfaceHandle");
    }
    if let Value::List(want) = v {
        for (i, x) in l.iter().enumerate() {
            match x {
                Value::List(have) if Rc::ptr_eq(have, want) => return Ok(Some(i)),
                Value::List(_) => {
                    return error_code(
                        "Unable to compare operands of type NavList`1 with NavList`1.",
                        "InvalidComparison",
                    );
                }
                _ => {}
            }
        }
        return Ok(None);
    }
    // The same for a Dictionary: the same one is found, any other raises (corpus:"LT CS Collections":
    // DictionaryList_ContainsAndIndexOf, `contains second`, `contains equal contents`).
    if let Value::Dictionary(want) = v {
        for (i, x) in l.iter().enumerate() {
            match x {
                Value::Dictionary(have) if Rc::ptr_eq(have, want) => return Ok(Some(i)),
                Value::Dictionary(_) => {
                    return error_code(
                        "Unable to compare operands of type NavDictionary`2 with NavDictionary`2.",
                        "InvalidComparison",
                    );
                }
                _ => {}
            }
        }
        return Ok(None);
    }
    position(l, v, member)
}

fn position(l: &[Value], v: &Value, member: &str) -> Result<Option<usize>, Signal> {
    for (i, x) in l.iter().enumerate() {
        if search_eq(x, v, member)? {
            return Ok(Some(i));
        }
    }
    Ok(None)
}

fn error_code<T>(message: &str, code: &str) -> Result<T, Signal> {
    Err(Signal::Error(Box::new(crate::native::AlError {
        message: message.into(),
        code: code.into(),
        call_stack: String::new(),
        ..Default::default()
    })))
}

fn not_classified() -> crate::native::ErrorOrigin {
    crate::native::ErrorOrigin::Redacted(crate::native::NOT_CLASSIFIED.into())
}

const LIST_INVALID: &str = "An invalid argument was passed to a 'List' data type method.";

/// `List.Get` with an index past the end, in both forms (corpus:"Test List Trappable Error"/List_EmptyListGetVar_SurfacesRealOutOfRangeError, corpus:"Test List Trappable Error"/List_EmptyListGet_SurfacesRealOutOfRangeError).
fn list_get_error<T>() -> Result<T, Signal> {
    error_code(LIST_INVALID, "ArgumentOutOfRange")
}

/// `Dictionary.Get` of a missing key: pinned for the `Get(Key, var Value)` form
/// (corpus:"Test Collections Dictionary"/DictAsMethodLocal_GetOnMissingKeyErrors); the value form is only pinned to raise
/// (corpus:"Test Collection Contracts"/Dictionary_Get_MissingKey_Throws), and is assumed to say the same (probes-needed).
fn key_not_found<T>() -> Result<T, Signal> {
    error_code("The given key was not present in the dictionary.", "KeyNotFound")
}

/// An index outside the list (corpus:"PA Misc Contracts"/Dictionary_List_ErrorTexts: Get, RemoveAt, Set,
/// Insert and a range starting at 0 or past the count; code ArgumentOutOfRange).
fn out_of_range<T>() -> Result<T, Signal> {
    error_code(LIST_INVALID, "ArgumentOutOfRange")
}

/// A range that reaches past the end of the list (code Argument).
fn range_past_end<T>() -> Result<T, Signal> {
    error_code(LIST_INVALID, "Argument")
}

/// `done`, or false for the list errors when the result is used.
fn false_when_used(ret_used: bool, done: Result<Value, Signal>) -> Result<Value, Signal> {
    match done {
        Err(Signal::Error(e)) if ret_used && e.message == LIST_INVALID => Ok(Value::Boolean(false)),
        other => other,
    }
}

/// AL list indexes are 1-based.
fn index(v: &Value) -> Result<usize, Signal> {
    match v {
        Value::Integer(i) if *i >= 1 => Ok(*i as usize - 1),
        _ => out_of_range(),
    }
}

fn count(v: &Value) -> Result<usize, Signal> {
    match v {
        Value::Integer(i) if *i >= 0 => Ok(*i as usize),
        _ => out_of_range(),
    }
}

fn list_items(v: &Value) -> Result<Vec<Value>, Signal> {
    match v {
        Value::List(l) => Ok(l.borrow().to_vec()),
        other => Err(Signal::unsupported(format!("{} is not a list", other.describe()))),
    }
}

/// A read does not count as a change, so it may run inside a `foreach` over the same list: IndexOf (misc/lt-u-obsolete-pending/
/// corpus:"LT U Obsolete Pending Tests"/Pending_CodeunitInterfaceEnum_StillRun), Count, Get, Get(i, var), Contains, LastIndexOf and GetRange (corpus:"LT ClT Ref Semantics"/PW_Foreach_ListReadsWhileIterating
/// PW_Foreach_ListReadsWhileIterating, corpus:"LT ClT Ref Semantics"/RW_Foreach_ReadAndAddThroughByValueParam RW_Foreach_ReadAndAddThroughByValueParam). The changing methods raise "Collection
/// was modified" (corpus:"LT ClT Ref Semantics"/Foreach_ListAddWhileIterating, corpus:"LT ClT Ref Semantics"/Foreach_ListRemoveWhileIterating, corpus:"LT ClT Ref Semantics"/Foreach_ListSetWhileIterating, corpus:"LT ClT Ref Semantics"/Foreach_ListInsertWhileIterating).
fn read_list<T>(r: Option<&mut Value>, f: impl FnOnce(&[Value]) -> Result<T, Signal>) -> Result<T, Signal> {
    match r {
        Some(Value::List(l)) => f(&l.borrow()),
        other => Err(Signal::unsupported(format!("list method on {}", other.describe()))),
    }
}

/// The list a mutator changes. `ListVec` counts a change at each mutable borrow of its items, and a `foreach` over the list
/// raises once the count moved: `f` borrows them mutably only for a call that changes them, so one that raises, answers
/// false or has nothing to add or remove leaves the loop running (corpus PR 2491, merged, not pinned yet:
/// ListSetForeachAssert.al; the other such calls: `Assumption::ListCallThatChangedNothing`).
fn with_list<T>(r: Option<&mut Value>, f: impl FnOnce(&mut ListVec) -> Result<T, Signal>) -> Result<T, Signal> {
    with_list_checked(r, Some(|_| true), read_only_error, f)
}

/// [`with_list`] for a call with an index or a count: `fits` says whether its arguments are inside a list of that
/// length, and is `None` for an index below 1 or a negative count. A read-only list raises NotSupportedOperation; with
/// arguments that do not fit it answers `unfit`. That answer is marked (`Assumption::ListReadOnlyChange`) only where it
/// differs from the earlier one: ArgumentOutOfRange for an argument that is no index or count, else NotSupportedOperation.
///
/// A call counts in [`ListVec::unchanged_calls`] only if it would end a `foreach` had it been counted as a change. A
/// read-only list, an index below 1 and a negative count never did.
fn with_list_checked<T>(
    r: Option<&mut Value>,
    fits: Option<impl FnOnce(usize) -> bool>,
    unfit: fn() -> Result<T, Signal>,
    f: impl FnOnce(&mut ListVec) -> Result<T, Signal>,
) -> Result<T, Signal> {
    match r {
        // corpus:"LT CS Collections"/EnumOrdinals_Mutations (Reverse, Add, RemoveAt, Insert, Set, Remove, RemoveRange), EnumNames_Mutations.
        Some(Value::List(l)) if l.borrow().read_only => {
            let converted = fits.is_some();
            if fits.is_some_and(|fits| fits(l.borrow().len())) {
                return read_only_error();
            }
            let done = unfit();
            let earlier: Result<T, Signal> = if converted { read_only_error() } else { out_of_range() };
            if error_code_of(&done) != error_code_of(&earlier) {
                assume(Assumption::ListReadOnlyChange);
            }
            done
        }
        Some(Value::List(l)) => {
            let list = &mut *l.borrow_mut();
            let before = list.version;
            let done = f(list);
            if list.version == before && fits.is_some() {
                list.unchanged_calls = list.unchanged_calls.wrapping_add(1);
            }
            done
        }
        other => Err(Signal::unsupported(format!("list method on {}", other.describe()))),
    }
}

fn is_read_only(r: &Option<&mut Value>) -> bool {
    matches!(r, Some(Value::List(l)) if l.borrow().read_only)
}

/// With the result used, Insert, RemoveAt, RemoveRange and Set on a read-only list answer false and leave the error
/// they would raise as the last error (`Assumption::ListReadOnlyChange`).
fn read_only_false_when_used(c: &mut dyn Ctx, read_only: bool, done: Result<Value, Signal>) -> Result<Value, Signal> {
    match done {
        Err(Signal::Error(e)) if read_only && c.ret_used() => {
            assume(Assumption::ListReadOnlyChange);
            c.set_last_error(*e);
            Ok(Value::Boolean(false))
        }
        other => other,
    }
}

/// The Decimal that a List holds at the 1-based index `at`, or a Dictionary under the key `at`: the old value
/// `List.Set(I, New, Old)` and `Dictionary.Set(K, New, Old)` are about to hand out. `None`: nothing there, or no Decimal; the call
/// itself answers that, and so it does for a read-only list.
pub fn held_decimal(r: &Value, at: &Value) -> Option<rust_decimal::Decimal> {
    let held = match r {
        Value::List(l) if !l.borrow().read_only => l.borrow().get(index(at).ok()?).cloned(),
        Value::Dictionary(d) => {
            let d = d.borrow();
            find_key(&d, at, "Set").ok()?.map(|i| d[i].1.clone())
        }
        _ => None,
    };
    match held {
        Some(Value::Decimal(d)) => Some(d),
        _ => None,
    }
}

/// The error code of a call that raised.
fn error_code_of<T>(done: &Result<T, Signal>) -> Option<&str> {
    match done {
        Err(Signal::Error(e)) => Some(&e.code),
        _ => None,
    }
}

/// A change of the read-only list of `Enum.Names()` or `Enum.Ordinals()` ([`ListVec::read_only`]).
pub(crate) fn read_only_error<T>() -> Result<T, Signal> {
    error_code("The requested operation is not supported.", "NotSupportedOperation")
}

/// A change to a read-only list that is not pinned is refused (`ListVec::read_only`).
fn refuse_read_only(r: &Option<&mut Value>, what: &str) -> Result<(), Signal> {
    match r {
        Some(Value::List(l)) if l.borrow().read_only => Err(Signal::unsupported(format!(
            "{what} on the list of Enum.Names or Enum.Ordinals (not pinned)"
        ))),
        _ => Ok(()),
    }
}

fn with_dict<T>(
    r: Option<&mut Value>,
    f: impl FnOnce(&mut Vec<(Value, Value)>) -> Result<T, Signal>,
) -> Result<T, Signal> {
    match r {
        Some(Value::Dictionary(d)) => f(&mut d.borrow_mut()),
        other => Err(Signal::unsupported(format!(
            "dictionary method on {}",
            other.describe()
        ))),
    }
}

#[allow(dead_code)]
fn _ctx(_: &dyn Ctx) {}
