use super::*;

/// `Enum.AsInteger()`: the ordinal (corpus:"Test Enum"/Enum_Ordinal_ReturnsInteger, corpus:"Test Enum"/Enum_Default_IsFirstValue).
pub(super) fn enum_as_integer(_: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> Result<Value, Signal> {
    match r {
        Some(Value::Enum(_, o)) => Ok(Value::Integer(*o)),
        other => unsupported(format!("AsInteger of {}", other.describe())),
    }
}

/// The enum a type-level call (`"Name".Names()`) or a call on a variable names: lowering passes
/// the enum object as the receiver value.
fn enum_receiver(r: Option<&mut Value>, what: &str) -> Result<u32, Signal> {
    let Some(Value::Enum(id, _)) = r else {
        return unsupported(format!("{what} without an enum receiver"));
    };
    Ok(*id)
}

/// What a context without enum objects answers.
fn no_metadata<T>(what: &str) -> Result<T, Signal> {
    unsupported(format!("{what}: this context has no enum metadata"))
}

/// The values of the enum a call names, in the order AL sees them in.
fn listed_members(ctx: &dyn Ctx, r: Option<&mut Value>, what: &str) -> Result<Vec<(i32, String)>, Signal> {
    let id = enum_receiver(r, what)?;
    ctx.enum_member_list(id).map_or_else(|| no_metadata(what), Ok)
}

/// `Enum.Names()`: every declared name, the blank ordinal included
/// (corpus:"Test Enum Names Contracts"), position by position those of `Ordinals()`. The order is
/// `Ctx::enum_member_list`'s.
pub(super) fn enum_names(ctx: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> Result<Value, Signal> {
    let members = listed_members(ctx, r, "Enum.Names")?;
    Ok(read_only_list(
        members.into_iter().map(|(_, n)| Value::Text(n.into())).collect(),
    ))
}

/// The lists of `Enum.Names()` and `Enum.Ordinals()` cannot be changed (corpus:"LT CS Collections":
/// EnumOrdinals_Mutations, EnumNames_Mutations).
pub(super) fn read_only_list(items: Vec<Value>) -> Value {
    let mut l: crate::value::ListVec = items.into();
    l.read_only = true;
    Value::List(Rc::new(std::cell::RefCell::new(l)))
}

/// `Enum.Ordinals()` (corpus:"Test System Extended"/EnumOrdinals_ContainsExpectedValues, corpus:"Test Language Edge Cases"/Enum_Ordinals_IncludesBlanks, corpus:"Test Language Edge Cases"/Enum_Ordinals_ContainsAllDefinedValues).
pub(super) fn enum_ordinals(ctx: &mut dyn Ctx, r: Option<&mut Value>, _: &mut [Value]) -> Result<Value, Signal> {
    let members = listed_members(ctx, r, "Enum.Ordinals")?;
    Ok(read_only_list(
        members.into_iter().map(|(o, _)| Value::Integer(o)).collect(),
    ))
}

/// `Enum.FromInteger(n)`: any number is carried, declared or not (corpus:"Test Enum"/Enum_FromInteger_OutOfRange_ReturnsOrdinal,
/// corpus:"EDI Default Impl Tests"/EnumInterface_UndeclaredOrdinal_UsesUnknownValueImplementation).
pub(super) fn enum_from_integer(ctx: &mut dyn Ctx, r: Option<&mut Value>, args: &mut [Value]) -> Result<Value, Signal> {
    let id = enum_receiver(r, "Enum.FromInteger")?;
    if ctx.enum_members(id).is_none() {
        return no_metadata("Enum.FromInteger");
    }
    // An Option argument converts to its ordinal, as any Integer parameter takes it.
    let n = match args.first() {
        Some(Value::Option(o, _)) => Some(*o),
        // A Variant that holds an Enum, a whole Decimal or a Text of digits takes the ordinal or the number
        // (corpus:"LT FI Variant"/FromInteger_VariantHolding asserts the holders Integer, Enum, Decimal and Text; no other holder is added).
        // A fraction or a text that is not a whole number is not pinned.
        Some(Value::Enum(_, o)) => Some(*o),
        Some(Value::Decimal(d)) if d.fract().is_zero() => i32::try_from(d.trunc()).ok(),
        Some(Value::Text(t)) if !t.is_empty() && t.trim_start_matches('-').chars().all(|c| c.is_ascii_digit()) => {
            t.parse::<i32>().ok()
        }
        _ => int_arg(args, 0).and_then(|n| i32::try_from(n).ok()),
    };
    match n {
        Some(n) => Ok(Value::Enum(id, n)),
        None => unsupported("Enum.FromInteger with a number outside the Integer range"),
    }
}
