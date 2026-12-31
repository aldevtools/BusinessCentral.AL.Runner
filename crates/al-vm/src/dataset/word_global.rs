//! Word PDF global column eligibility. Corpus PRs 2087 and 3066 use one
//! OnAfterGetRecord case over a stored mode field. Rebuild the text on every row.
//! Copying an arbitrary field, calling a procedure or assigning before the scan
//! gives no evidence about line breaks here.
use al_builtins::{builtin_id::ids, value::RtType};
use al_ir::{Arg, BinOp, Const, Expr, Object, Place, Stmt};

fn body(s: &[Stmt]) -> Vec<&Stmt> {
    s.iter().filter(|x| !matches!(x, Stmt::Pos(_))).collect()
}

fn error(s: &[Stmt]) -> bool {
    matches!(body(s).as_slice(), [Stmt::Expr(Expr::Builtin {id, args, ..})]
        if *id == ids::DIALOG_ERROR_2 && matches!(args.as_slice(), [Arg::Value(Expr::Const(Const::Text(_)))]))
}

fn char_at(s: &Stmt, pos: i32, ch: i32) -> bool {
    matches!(s, Stmt::Assign(Place::Index(place, index), Expr::Convert(RtType::Char, value))
        if **place == Place::Local(0) && index.as_slice() == [Expr::Const(Const::Integer(pos))]
        && **value == Expr::Const(Const::Integer(ch)))
}

fn assignment(s: &Stmt, slot: usize) -> Option<&Expr> {
    match s {
        Stmt::Assign(Place::Global(n), Expr::Convert(RtType::Text(None), x)) if *n == slot => Some(x),
        _ => None,
    }
}

fn literal(e: &Expr) -> bool {
    matches!(e, Expr::Const(Const::Text(s)) if !s.is_empty() && !s.contains(['\r','\n']))
}

fn first_pair(e: &Expr) -> bool {
    matches!(e, Expr::Binary(BinOp::Add, left, last) if literal(last)
        && matches!(&**left, Expr::Binary(BinOp::Add, first, pair)
            if literal(first) && **pair == Expr::Load(Place::Local(0))))
}

fn append(s: &Stmt, slot: usize, numbered: bool) -> bool {
    let Some(Expr::Binary(BinOp::Add, prior, rest)) = assignment(s, slot) else {
        return false;
    };
    let Expr::Binary(BinOp::Add, pair, suffix) = &**rest else {
        return false;
    };
    **prior == Expr::Load(Place::Global(slot))
        && **pair == Expr::Load(Place::Local(0))
        && if numbered {
            matches!(&**suffix, Expr::Builtin{id,args,..} if *id==ids::SYSTEM_FORMAT_1
                && matches!(args.as_slice(),[Arg::Value(Expr::Load(Place::Local(1)))]))
        } else {
            literal(suffix)
        }
}

fn extra(s: &Stmt, mode: &Expr, slot: usize, many: bool) -> bool {
    let Stmt::If(Expr::Binary(BinOp::Eq, field, tag), yes, no) = s else {
        return false;
    };
    if **field != *mode || !literal(tag) || !no.is_empty() {
        return false;
    }
    match body(yes).as_slice() {
        [one] if !many => append(one, slot, false),
        [
            pad,
            Stmt::For {
                var: Place::Local(1),
                from: Expr::Const(Const::Integer(1)),
                to: Expr::Const(Const::Integer(end)),
                down: false,
                body: steps,
            },
        ] if many && *end > 0 => {
            matches!(assignment(pad,slot), Some(Expr::Builtin{id,args,..}) if *id==ids::TEXT_PADSTR_1 &&
            matches!(args.as_slice(),[Arg::Value(a),Arg::Value(Expr::Const(Const::Integer(width))),Arg::Value(b)] if *width > 0 && literal(a) && literal(b)))
                && matches!(body(steps).as_slice(),[one] if append(one,slot,true))
        }
        _ => false,
    }
}

pub(crate) fn measured(o: &Object, source: &[Stmt]) -> bool {
    let Some(r) = &o.report else { return false };
    let [item] = r.items.as_slice() else { return false };
    let [col] = item.columns.as_slice() else { return false };
    let [Stmt::Exit(Some(Expr::Load(Place::Global(g))))] = source else {
        return false;
    };
    if r.processing_only
        || r.has_request_page
        || r.on_init.is_some()
        || r.on_pre.is_some()
        || r.on_pre_rendering.is_some()
        || !r.extensions.is_empty()
        || item.on_pre.is_some()
        || item.on_post.is_some()
        || col.include_caption
        || !col.stated_properties.is_empty()
        || !matches!(o.globals[*g].ty, RtType::Text(None))
    {
        return false;
    }
    let (Some(after), Some(post)) = (item.on_after_get, r.on_post) else {
        return false;
    };
    if !matches!(body(o.routines[post].body.stmts()).as_slice(),
        [Stmt::If(Expr::Binary(BinOp::Eq,a,b),yes,no)] if **a==Expr::Load(Place::Global(*g))
            && matches!(&**b,Expr::Const(Const::Text(t)) if t.is_empty()) && error(yes) && no.is_empty())
    {
        return false;
    }
    let routine = &o.routines[after];
    if !matches!(routine.locals.first().map(|x| &x.ty), Some(RtType::Text(Some(2)))) {
        return false;
    }
    let stmts = body(routine.body.stmts());
    let [
        Stmt::Case {
            scrutinee,
            branches,
            otherwise,
        },
    ] = stmts.as_slice()
    else {
        return false;
    };
    let [(plain_tag, plain), (tags, paired)] = branches.as_slice() else {
        return false;
    };
    if !matches!(scrutinee,Expr::Load(Place::Field(base,_)) if matches!(&**base,Place::Global(n) if Some(*n)==item.slot))
        || !error(otherwise)
        || !plain_tag
            .iter()
            .chain(tags)
            .all(|t| matches!(t, al_ir::SetElem::One(e) if literal(e)))
        || plain_tag.len() != 1
        || !matches!(body(plain).as_slice(), [one] if assignment(one,*g).is_some_and(literal))
    {
        return false;
    }
    let parts = body(paired);
    let [cr, lf, first, second, rest @ ..] = parts.as_slice() else {
        return false;
    };
    char_at(cr, 1, 13)
        && char_at(lf, 2, 10)
        && assignment(first, *g).is_some_and(first_pair)
        && extra(second, scrutinee, *g, false)
        && match rest {
            [] => tags.len() == 2,
            [many] => tags.len() == 3 && extra(many, scrutinee, *g, true),
            _ => false,
        }
}

impl crate::Session {
    /// A single equality on the whole key lets at most one row reach the trigger.
    pub(crate) fn word_pdf_input(
        &self,
        object: usize,
        report: &al_ir::Report,
        rr: Option<&al_builtins::value::Value>,
    ) -> bool {
        use al_builtins::{
            filter::FilterExpr,
            value::{LibraryValue, Value},
        };
        let [item] = report.items.as_slice() else { return false };
        let Some(Value::Library(_, h)) = rr else { return false };
        let handle = h.borrow();
        let LibraryValue::RecordRef(rec) = &*handle else {
            return false;
        };
        let state = rec.borrow();
        let table = state.table as usize;
        let Some(t) = self.engine.tables[table].as_ref() else {
            return false;
        };
        let events = &self.engine.events;
        item.table == Some(table)
            && item.view.as_deref().and_then(|v| crate::views::sorting_only_key(t, v)) == Some(0)
            && !state.marked_only
            && matches!(state.filters.as_slice(), [f] if f.group == 0 && t.keys.first().is_some_and(|k| k == &[f.field])
                && matches!(&f.expr, FilterExpr::Range(Some(a),Some(b)) if matches!(a,Value::Integer(_)) && a.identical(b)))
            && self
                .frames
                .last()
                .is_some_and(|&o| Self::is_test_codeunit(&self.engine.program.objects[o]))
            && !events.any_subscriber_of(object)
            // The original repro loads Base Application. Its Report Management subscriber
            // is present even in a clean session (reports/permission_gates.rs).
            // Word PDF does not dispatch these events (save_as_raises_events).
            && ["substitutereport", "ondocumentready"].into_iter().all(|event| {
                let publisher = crate::events::REPORTING_TRIGGERS;
                events.missing_at(publisher, event).is_empty()
                    && events.subscribers_at(publisher, event).into_iter().flatten().all(|sub| {
                        let app = self.engine.program.objects[sub.object].app;
                        self.of_microsoft_app(app) && self.of_base_application(app)
                    })
            })
    }
}
