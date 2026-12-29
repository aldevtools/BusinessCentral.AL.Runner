//! Lowering of the arguments and members of `DotNet` values (ADR-014).
//!
//! Entry points: `dotnet_arg`, `dotnet_member`.
use super::*;

impl Lowerer<'_> {
    /// An argument of a DotNet member: a plain variable goes by place, so a by-reference .NET
    /// parameter can write it back (ADR-014 section 4); anything else by value.
    pub(crate) fn dotnet_arg(&mut self, a: &SyntaxNode) -> L<ir::Arg> {
        let is_label = match self.res(a) {
            Some(Res::Local(n)) => self.local_labels.contains_key(n),
            Some(Res::Global(n)) => self.global_labels.contains_key(n),
            _ => false,
        };
        let variable = matches!(self.res(a), Some(Res::Local(_) | Res::Global(_) | Res::Field { .. }));
        if !is_label
            && variable
            && matches!(
                a.kind(),
                SyntaxKind::NameRef | SyntaxKind::MemberExpr | SyntaxKind::IndexExpr
            )
        {
            if let Ok(p) = self.place(a) {
                return Ok(ir::Arg::Ref(p));
            }
        }
        Ok(ir::Arg::Value(self.expr(a)?))
    }

    /// A member of a DotNet value (ADR-014): `callee` is the member expression, `op` says what to
    /// do to it. A call named like the receiver's alias is the constructor.
    /// Whether the member `name` is the constructor of the declared DotNet type `i`: its alias or its simple type name.
    pub(crate) fn dotnet_ctor_name(&self, i: usize, name: &str) -> bool {
        let decl = &self.ws.dotnet[i].decl;
        let simple = decl.type_name.rsplit('.').next().unwrap_or("");
        decl.alias.eq_ignore_ascii_case(name) || simple.eq_ignore_ascii_case(name)
    }

    pub(crate) fn dotnet_member(
        &mut self,
        _node: &SyntaxNode,
        callee: &SyntaxNode,
        name: &str,
        op: ir::DotNetOp,
        args: Vec<ir::Arg>,
    ) -> L<ir::Expr> {
        let recv = callee
            .children()
            .next()
            .filter(|_| callee.kind() == SyntaxKind::MemberExpr)
            .ok_or("a DotNet member without a receiver is not lowered")?;
        let Ty::DotNet(alias) = self.ty_of(&recv) else {
            return Err(format!("`{name}` is not a member of a DotNet value"));
        };
        let ty = if alias.is_empty() {
            None
        } else {
            Some(self.ws.resolve_dotnet(self.file, &alias).ok_or_else(|| {
                format!(
                    "DotNet '{}' has no dotnet {{ }} declaration in this app or its dependencies",
                    crate::types::display_name(&alias)
                )
            })?)
        };
        if let Some(var) = self.with_events_timer(&recv) {
            let ctor = ty.is_some_and(|i| self.dotnet_ctor_name(i, name));
            self.with_events_timer_member(&var, &op, ctor, args.len())?;
        }
        if let Some(var) = self.with_events_no_trigger(&recv) {
            self.with_events_no_trigger_member(&var, &op)?;
        }
        // A `[RunOnClient]` variable: BC runs its calls on the client and a test session has none, so the constructor, a
        // client feature's `Create` and a static call raise DotNetFromAlNotSupported
        // (onprem-dotnet/lt-bg-runonclient/BgRunOnClient.al:122-150 for a constructor and Environment.MachineName,
        // :186-209 and :226-236 for `Create` and a constructor in a local variable; corpus:"LT AC Dn RunOnClient"/AC_DnRunOnClient_GlobalVariable for a
        // global one). Only these members are pinned; any other member of such a variable stays refused.
        if let (Some(why), ir::DotNetOp::Call(_)) = (self.run_on_client_var(&recv), &op) {
            let simple = ty
                .map(|i| {
                    self.ws.dotnet[i]
                        .decl
                        .type_name
                        .rsplit('.')
                        .next()
                        .unwrap_or("")
                        .to_string()
                })
                .unwrap_or_default();
            let simple = simple.split('`').next().unwrap_or("").to_string();
            // The client features' static IsAvailable() answers No in a test session
            // (corpus:"LT BG RunOnClient"/BG_RunOnClient_ClientFeatures_IsAvailable, the seven types of the probe; measured on Windows).
            // `Tour` answers the same for the two declarations corpus PR 3036 (open) measures, on an assumption.
            if name.eq_ignore_ascii_case("IsAvailable") && args.is_empty() {
                let clr = ty
                    .map(|i| self.ws.dotnet[i].decl.type_name.as_str())
                    .unwrap_or_default();
                let tour = clr == al_builtins::dotnet_sigs::CLIENT_TOUR && self.client_tour_declaration(&recv);
                if tour {
                    self.assume(al_builtins::assumptions::Assumption::RunOnClientTourIsAvailable);
                }
                if tour || al_builtins::dotnet_sigs::is_client_capability(clr) {
                    return Ok(ir::Expr::Const(ir::Const::Boolean(false)));
                }
            }
            let ctor = ty.is_some_and(|i| self.ws.dotnet[i].decl.alias.eq_ignore_ascii_case(name))
                || simple.eq_ignore_ascii_case(name);
            if ctor || al_builtins::dotnet_sigs::run_on_client_fails(name) {
                // Pinned by corpus:"LT BG RunOnClient" TY_RunOnClient_GuiAllowedGuard_CameraCreate (was assumption `run-on-client-create`),
                // and for System.IO.Directory by Y16_RunOnClient_FileManagementDirectory (corpus master 92fdde19).
                let key = format!("{why}: {name}");
                self.run_failures.insert(
                    key.clone(),
                    (
                        al_builtins::dotnet_sigs::DOTNET_FROM_AL_NOT_SUPPORTED_TEXT.into(),
                        al_builtins::dotnet_sigs::DOTNET_FROM_AL_NOT_SUPPORTED_CODE.into(),
                    ),
                );
                return Err(key);
            }
        }
        // Any other call on a `[RunOnClient]` variable runs on the client too, which a test session does not have: it is
        // refused when it runs (not pinned for a member of a variable that never holds an object). The call keeps its
        // arguments, so the reach of the routine stays known: it writes nothing on the service tier but through them.
        if let (Some(why), ir::DotNetOp::Call(_)) = (self.run_on_client_var(&recv), &op) {
            return Ok(ir::Expr::DotNet {
                ty: None,
                receiver: Some(Box::new(ir::Expr::DotNet {
                    ty: None,
                    receiver: None,
                    op: ir::DotNetOp::ClientNull,
                    args: Vec::new(),
                })),
                op: ir::DotNetOp::ClientCall(why),
                args,
            });
        }
        if let (Some(i), ir::DotNetOp::Call(_)) = (ty, &op) {
            // The constructor is named like the alias or like the CLR type: the probe app declares
            // alias `DnStringBuilder` for `System.Text.StringBuilder` and calls `Builder.StringBuilder()`
            // (corpus:"Test DotNet Value Kinds", codeunit 61400).
            let decl = &self.ws.dotnet[i].decl;
            let simple = decl.type_name.rsplit('.').next().unwrap_or("");
            let simple = simple.split('`').next().unwrap_or(simple);
            if decl.alias.eq_ignore_ascii_case(name) || simple.eq_ignore_ascii_case(name) {
                return Ok(ir::Expr::DotNet {
                    ty,
                    receiver: None,
                    op: ir::DotNetOp::Construct,
                    args,
                });
            }
        }
        Ok(ir::Expr::DotNet {
            ty,
            receiver: Some(Box::new(self.expr(&recv)?)),
            op,
            args,
        })
    }

    /// Whether the `[RunOnClient]` variable `recv` is declared as a `Tour` cell of corpus PR 3036 declares it: a local
    /// variable of a codeunit, or a `[WithEvents]` global of a page with both `Tour` triggers (page 1990's shape).
    fn client_tour_declaration(&self, recv: &SyntaxNode) -> bool {
        let kind = self.ws.objects[self.oi].kind;
        match self.res(recv) {
            Some(Res::Local(_)) => kind == ObjKind::Codeunit,
            Some(Res::Global(name)) if kind == ObjKind::Page => {
                let with_events = self
                    .global_var_attrs
                    .get(name)
                    .is_some_and(|a| a.iter().any(|a| a == "withevents"));
                let obj = self.ws.object_ast(self.oi);
                with_events
                    && ["tourended", "spotlighttourended"].iter().all(|event| {
                        let trigger = format!("{}::{event}", name.to_lowercase());
                        obj.triggers().any(|t| t.name().eq_ignore_ascii_case(&trigger))
                    })
            }
            _ => false,
        }
    }

    /// The reason text when `recv` is a variable declared `[RunOnClient]`.
    pub(crate) fn run_on_client_var(&self, recv: &SyntaxNode) -> Option<String> {
        if recv.kind() != SyntaxKind::NameRef {
            return None;
        }
        let (name, local) = match self.res(recv)? {
            Res::Local(n) => (n, true),
            Res::Global(n) if !self.in_request_page => (n, false),
            _ => return None,
        };
        let attrs = if local {
            self.local_var_attrs.get(name)
        } else {
            self.global_var_attrs.get(name)
        }?;
        attrs
            .iter()
            .any(|a| a == "runonclient")
            .then(|| format!("variable `{name}` has the attribute RunOnClient, which is not supported"))
    }

    /// A `[RunOnClient]` variable read by a plain `:=` (the assignment `n`) into a service-tier DotNet variable (`run_on_client_value`). A Variant
    /// holds the client variable's null, which is a DotNet value (corpus master 92fdde19, onprem-dotnet/lt-bg-runonclient/
    /// BgRunOnClient.al:454-466 `variant isdotnet=Yes`). `None` for any other assignment.
    pub(crate) fn run_on_client_assigned(&self, n: &SyntaxNode, target: &Ty, rhs: &SyntaxNode) -> Option<ir::Expr> {
        let compound = sig_tokens(n).into_iter().any(|t| {
            matches!(
                t.kind(),
                SyntaxKind::PlusAssign | SyntaxKind::MinusAssign | SyntaxKind::StarAssign | SyntaxKind::SlashAssign
            )
        });
        if compound {
            return None;
        }
        let v = self.run_on_client_value(rhs)?;
        match target {
            Ty::DotNet(_) => Some(v),
            Ty::Variant => Some(ir::Expr::DotNet {
                ty: None,
                receiver: None,
                op: ir::DotNetOp::ClientNull,
                args: Vec::new(),
            }),
            _ => None,
        }
    }

    /// A `[RunOnClient]` variable handed to a DotNet parameter. To a `var` parameter, the parameter stands for the client
    /// variable, so a call on it runs on the client (corpus master 92fdde19,
    /// corpus:"LT BG RunOnClient"/Y16_RunOnClient_CreateThroughVarParameter; corpus:"LT BG RunOnClient"/Y16_RunOnClient_CameraPageShape_OnOpenByVar for the Camera page's OnOpen). Nothing comes back: the
    /// variable only ever holds null. To a by-value parameter it goes as `run_on_client_value`. `None` for any other argument.
    pub(crate) fn run_on_client_arg(&self, by_var: bool, ty: &Ty, a: &SyntaxNode) -> Option<ir::Arg> {
        if !matches!(ty, Ty::DotNet(_)) {
            return None;
        }
        if by_var {
            self.run_on_client_var(a)?;
            return Some(ir::Arg::Value(ir::Expr::DotNet {
                ty: None,
                receiver: None,
                op: ir::DotNetOp::ClientNull,
                args: Vec::new(),
            }));
        }
        self.run_on_client_value(a).map(ir::Arg::Value)
    }

    /// The value of a `[RunOnClient]` variable read on the service tier: its slot, which only ever holds null (the
    /// variable is never assigned: `run_on_client_assign` raises or refuses, and `Clear` keeps it). The null goes to a
    /// service-tier variable (corpus master 92fdde19, onprem-dotnet/lt-bg-runonclient/BgRunOnClient.al:410-420 and :436,
    /// `client to server`), into a Variant (:454-466) and to a by-value parameter (:244-262, the Camera page's
    /// `IsAvailable(CameraProvider)`).
    pub(crate) fn run_on_client_value(&self, n: &SyntaxNode) -> Option<ir::Expr> {
        self.run_on_client_var(n)?;
        let place = match self.res(n)? {
            Res::Local(name) => ir::Place::Local(*self.locals.get(name)?),
            Res::Global(name) => ir::Place::Global(*self.globals.get(name)?),
            _ => return None,
        };
        Some(ir::Expr::Load(place))
    }

    /// `X := rhs` where `X` is declared `[RunOnClient]`: the right side is lowered first (a `Create()` or a constructor raises
    /// there), then the assignment raises or is refused when it runs (`ir::DotNetOp::ClientAssign`; corpus master 92fdde19,
    /// onprem-dotnet/lt-bg-runonclient/BgRunOnClient.al:393-409 and :441-447 for a service-tier StringBuilder).
    pub(crate) fn run_on_client_assign(&mut self, n: &SyntaxNode, kids: &[SyntaxNode], why: String) -> L<ir::Stmt> {
        let plain = sig_tokens(n).iter().any(|t| t.kind() == SyntaxKind::Assign);
        if !plain || self.run_on_client_var(&kids[1]).is_some() {
            self.run_refusals.insert(why.clone());
            return Err(why);
        }
        let rhs = self.expr(&kids[1])?;
        Ok(ir::Stmt::Expr(ir::Expr::DotNet {
            ty: None,
            receiver: Some(Box::new(rhs)),
            op: ir::DotNetOp::ClientAssign,
            args: Vec::new(),
        }))
    }

    /// The argument of a DotNet parameter that is not an ordinary by-value copy: a `[RunOnClient]` variable
    /// (`run_on_client_arg`), or a variable handed to a by-value `MockGraphQuery` parameter, which goes by reference
    /// (`is_mock_graph_query`; the parameter's type was written in the file of `callee`, an (object, routine)). `None` for any
    /// other argument. A by-value mock parameter passed on to a `var` parameter marks its assumption (`note_mock_param_by_var`).
    pub(crate) fn dotnet_param_arg(
        &mut self,
        callee: (usize, usize),
        by_var: bool,
        ty: &Ty,
        a: &SyntaxNode,
    ) -> L<Option<ir::Arg>> {
        self.note_mock_param_by_var(by_var, a);
        Ok(self
            .run_on_client_arg(by_var, ty, a)
            .or_else(|| self.mock_by_ref(self.ws.objects[callee.0].file, by_var, ty, a)))
    }

    /// A variable handed to a by-value `MockGraphQuery` parameter (`ty`, written in `file`), by reference; `None` for any
    /// other parameter and for an argument that is no variable, which keeps the by-value copy. The one rule of a call by
    /// name (`dotnet_param_arg`) and of an interface call.
    pub(crate) fn mock_by_ref(&mut self, file: usize, by_var: bool, ty: &Ty, a: &SyntaxNode) -> Option<ir::Arg> {
        if by_var || !self.is_mock_graph_query(file, ty) {
            return None;
        }
        self.place(a).ok().map(ir::Arg::Ref)
    }

    /// Whether `ty`, a type written in `file`, is the DotNet class `MockGraphQuery`. A parameter of this class goes
    /// by reference even when it is written by value: Microsoft's "MockGraphQuery Test Library".GetMockGraphQuery assigns the
    /// mock to a by-value parameter, and the caller's variable then holds it (corpus
    /// tests/al-language-onprem-dotnet/dotnet/graph-mock/Y58MockGraphQuery.al, AadGraph_Mock_SaaS_ReadsMock, which passes on
    /// BC 27.5, 28.5 and 29.0 only when GraphQuery(MockGraphQuery) of the "Azure AD Graph Test Library" reads that mock).
    /// Measured: that one by-value parameter of that class, called by name, reaches the caller while the caller's variable is
    /// empty. Which assignment to the parameter is served is decided when it runs, by how the parameter was bound
    /// (`DotNetOp::MockParamAssign`, al-vm `dotnet/mock_param.rs`); passing it on by `var` is assumed (`note_mock_param_by_var`). The
    /// other classes keep the by-value copy as on main, until a probe measures them (`docs/probes-needed.md`, row
    /// "DotNet MockGraphQuery").
    pub(crate) fn is_mock_graph_query(&self, file: usize, ty: &Ty) -> bool {
        let Ty::DotNet(alias) = ty else { return false };
        self.ws
            .resolve_dotnet(file, alias)
            .is_some_and(|i| self.ws.dotnet[i].decl.type_name == al_builtins::dotnet_sigs::MOCK_GRAPH_QUERY)
    }

    /// Whether `a` names a by-value `MockGraphQuery` parameter of the routine being lowered. Such a parameter stands for the
    /// caller's variable: it may be read, assigned (`MockParamAssign`) and passed on.
    fn is_mock_value_param(&self, a: &SyntaxNode) -> bool {
        matches!(self.res(a), Some(Res::Local(n))
            if self.locals.get(n).and_then(|&j| self.mock_value_params.get(j)).copied().unwrap_or(false))
    }

    /// A call that hands `a`, a by-value `MockGraphQuery` parameter of this routine, to a parameter passed by `var`: the
    /// callee then works on the first caller's variable (assumption `mock-graph-query-by-value-parameter`).
    pub(crate) fn note_mock_param_by_var(&self, by_var: bool, a: &SyntaxNode) {
        if by_var && self.is_mock_value_param(a) {
            self.assume(al_builtins::assumptions::Assumption::MockGraphQueryByValueParameter);
        }
    }

    /// `P := value` where `P` is a `var` DotNet parameter: it stands for a `[RunOnClient]` variable when the caller passed one
    /// (`ir::DotNetOp::ClientNull`), and then the assignment is that of the variable (`run_on_client_assign`).
    pub(crate) fn guard_var_dotnet_param(&self, place: &ir::Place, target_ty: &Ty, value: ir::Expr) -> ir::Expr {
        match place {
            ir::Place::Local(j)
                if self.var_params.get(*j).copied().unwrap_or(false) && matches!(target_ty, Ty::DotNet(_)) =>
            {
                let by_value_mock = self.mock_value_params.get(*j).copied().unwrap_or(false);
                ir::Expr::DotNet {
                    ty: None,
                    receiver: Some(Box::new(value)),
                    op: if by_value_mock {
                        ir::DotNetOp::MockParamAssign
                    } else {
                        ir::DotNetOp::ClientAssign
                    },
                    args: vec![ir::Arg::Ref(place.clone())],
                }
            }
            _ => value,
        }
    }

    /// `GetDotNetType(x)` (tests/al-language-onprem-dotnet/lt-dotnet-interop/DotNetType*.al). The static type of the argument
    /// says what the VM does with its value (`al-vm/src/dotnet/gettype.rs`): the second argument is that decision as text.
    pub(crate) fn get_dotnet_type_call(&mut self, args: &[SyntaxNode]) -> L<ir::Expr> {
        let [arg] = args else {
            return Err("GetDotNetType takes one argument".into());
        };
        let fixed = |clr: &str| format!("fixed:{clr}");
        let (spec, with_value) = match self.ty_of(arg) {
            // corpus:"LT DotNetType Scalars": an Option is an Int32, a Code and a Text a String, a Date and a Time a DateTime.
            Ty::Integer | Ty::Option(_) => (fixed("System.Int32"), true),
            // An AL Enum is an Int32 (dotnet/dotnet/BbGetDotNetType.al:341), pinned for Enum "Sales Document Type" only.
            Ty::Enum(name) if name.eq_ignore_ascii_case("Sales Document Type") => (fixed("System.Int32"), true),
            Ty::Enum(name) => {
                return Err(format!(
                    "GetDotNetType of an Enum other than \"Sales Document Type\" (Enum \"{name}\") is not pinned (docs/probes-needed.md)"
                ));
            }
            // corpus:"LT BB GetDotNetType"/GetDotNetType_DateFormula.
            Ty::DateFormula => (
                "error:GetDotNetType() does not support the type Microsoft.Dynamics.Nav.Runtime.NavDateFormula."
                    .to_string(),
                false,
            ),
            Ty::BigInteger => (fixed("System.Int64"), true),
            Ty::Decimal => (fixed("System.Decimal"), true),
            Ty::Boolean => (fixed("System.Boolean"), true),
            Ty::Byte => (fixed("System.Byte"), true),
            Ty::Char => (fixed("System.Char"), true),
            Ty::Text(_) | Ty::Code(_) => (fixed("System.String"), true),
            Ty::Date | Ty::Time | Ty::DateTime => (fixed("System.DateTime"), true),
            Ty::Duration => (fixed("System.TimeSpan"), true),
            Ty::Guid => (fixed("System.Guid"), true),
            // corpus:"LT DotNetType Record":`record_error`, `temporary_error`, `recordref_error`.
            Ty::Record { .. } => (
                "error:GetDotNetType() does not support the type <record class>.".to_string(),
                false,
            ),
            Ty::Builtin(b) if b.eq_ignore_ascii_case("RecordRef") => (
                "error:GetDotNetType() does not support the type Microsoft.Dynamics.Nav.Runtime.NavRecordRef."
                    .to_string(),
                false,
            ),
            Ty::Variant => ("variant".to_string(), true),
            Ty::DotNet(alias) => (
                format!("dotnet:{}", self.declared_clr_type(&alias).unwrap_or_default()),
                true,
            ),
            other => {
                return Err(format!(
                    "GetDotNetType of a {other} is not pinned (docs/probes-needed.md)"
                ));
            }
        };
        let value = if with_value {
            self.expr(arg)?
        } else {
            ir::Expr::Const(ir::Const::Boolean(false))
        };
        Ok(ir::Expr::Builtin {
            id: super::call::builtin_id("System.GetDotNetType#1")?,
            receiver: None,
            args: vec![
                ir::Arg::Value(value),
                ir::Arg::Value(ir::Expr::Const(ir::Const::Text(spec))),
            ],
            ret_used: true,
        })
    }
}
