//! Where the bytecode uses an xmlport variable for the first time (`xmlports/init_trigger.rs` owns the rule): one
//! `AuxSite::XmlPortFirstUse` after the receiver and before the arguments of a call, and after the right side of an assignment.
//! Nothing is emitted for an xmlport without OnInitXmlPort, or for a port's code that uses itself (`currXMLport`, `this`).

use super::*;
use crate::xmlports::init_trigger::init_trigger;

impl<'a> Compiler<'a> {
    /// The receiver of a call to a procedure of `object`, in a register of its own; its first use when that is an xmlport.
    pub(super) fn call_receiver(&mut self, object: usize, instance: Option<&'a ir::Expr>) -> R<Option<u16>> {
        let Some(e) = instance else { return Ok(None) };
        let r = self.expr_copy(e)?;
        if self.runs_init(object, e) {
            self.aux(AuxSite::XmlPortFirstUse, r, r);
        }
        Ok(Some(r))
    }

    /// The first use of the receiver `a` in register `r` of an `Xmlport` builtin.
    pub(super) fn builtin_receiver_use(&mut self, a: &ir::Arg, r: u16) {
        let runs = match a {
            ir::Arg::Ref(p) => self.xmlport_place(p).is_none_or(|o| self.has_init(o)),
            ir::Arg::Value(ir::Expr::ThisInstance) => false,
            ir::Arg::Value(ir::Expr::Load(p)) => self.xmlport_place(p).is_none_or(|o| self.has_init(o)),
            ir::Arg::Value(_) => true,
        };
        if runs {
            self.aux(AuxSite::XmlPortFirstUse, r, r);
        }
    }

    /// `p := e` for an xmlport variable `p` whose port has OnInitXmlPort: the use of `e` as its value, then the store. False
    /// (nothing emitted) for every other place. `single`: the `Op::SingleWrite` of a global `p`.
    pub(super) fn assign_xmlport(
        &mut self,
        p: &'a ir::Place,
        e: &'a ir::Expr,
        single: Option<(u32, SingleWriteKind)>,
    ) -> R<bool> {
        if !self.xmlport_place(p).is_some_and(|o| self.runs_init(o, e)) {
            return Ok(false);
        }
        let a = self.expr_copy(e)?;
        self.aux(AuxSite::XmlPortFirstUse, a, a);
        let rp = self.rplace(p)?;
        let p = self.place(&rp);
        if let Some((i, kind)) = single {
            self.emit(Op::SingleWrite { i, kind });
        }
        self.emit(Op::StorePlace {
            p,
            a,
            fr: false,
            own: None,
        });
        Ok(true)
    }

    fn runs_init(&self, object: usize, e: &ir::Expr) -> bool {
        !matches!(e, ir::Expr::ThisInstance) && self.has_init(object)
    }

    fn has_init(&self, object: usize) -> bool {
        self.program.objects.get(object).is_some_and(|o| init_trigger(o).is_some())
    }

    /// The object of the xmlport variable, or element of an array of them, that `p` names; `None` when the type of `p` is not
    /// known here or is no object variable.
    fn xmlport_place(&self, p: &ir::Place) -> Option<usize> {
        fn declared<'t>(c: &'t Compiler<'_>, p: &ir::Place) -> Option<&'t RtType> {
            match p {
                ir::Place::Local(i) => c.locals_ty.get(*i),
                ir::Place::Global(g) => c.program.objects[c.object].globals.get(*g).map(|s| &s.ty),
                ir::Place::Index(base, _) => match declared(c, base)? {
                    RtType::Array(_, of) => Some(&**of),
                    _ => None,
                },
                _ => None,
            }
        }
        match declared(self, p)? {
            RtType::Codeunit(o) => Some(*o as usize),
            _ => None,
        }
    }
}
