//! `ArrayLen(Array[, Dimension])`: the shape of the array comes from its declared type, which array values do not keep
//! (streams/TestArrayStreamContracts.al ArrayLen_*). Entry point: `array_len`.
//!
//! A one-dimensional array without a dimension is measured when the call runs; a constant dimension folds to the declared
//! length; a dimension that is not a constant is evaluated when the call runs (`runtime_dimension`). Every call that is not
//! folded lowers to `System.ArrayLen#1` with one of the argument shapes `native::strings::array_len` reads.
use super::*;

impl<'a> Lowerer<'a> {
    pub(crate) fn array_len(&mut self, id: &str, args: &[SyntaxNode]) -> L<ir::Expr> {
        let arg = args.first().ok_or("ArrayLen without an argument")?;
        let Ty::Array(dims, _) = self.ty_of(arg) else {
            return Err("ArrayLen of something that is not an array variable".into());
        };
        // A one-dimensional array is measured when the call runs: a parameter holds the caller's array. The array a
        // procedure returns has the length its declaration gives (al-runner issue 6658).
        if dims.len() == 1 && args.len() == 1 && arg.kind() != SyntaxKind::CallExpr {
            return builtin(id, vec![ir::Arg::Ref(self.place(arg)?)]);
        }
        let dim = match args.get(1) {
            Some(d) => match self.expr(d)? {
                ir::Expr::Const(ir::Const::Integer(k)) => k,
                dim => return self.runtime_dimension(id, arg, &dims, d, dim),
            },
            None if dims.len() == 1 => 1,
            // Without a dimension the total number of elements
            // (streams/TestStreamsRuntimeContracts.al:ArrayLen_MultiDimensional_WithAndWithoutDimension).
            None => {
                let total: u32 = dims.iter().product();
                return Ok(ir::Expr::Const(ir::Const::Integer(total as i32)));
            }
        };
        match dim
            .checked_sub(1)
            .and_then(|k| usize::try_from(k).ok())
            .and_then(|k| dims.get(k))
        {
            Some(n) => Ok(ir::Expr::Const(ir::Const::Integer(*n as i32))),
            // A dimension outside the array raises when the call runs (collections/Arrays.al:ArrayLen_Values
            // `dim 3 of 2d`, `dim 0`).
            None => builtin(
                id,
                dimension_and_lengths(ir::Expr::Const(ir::Const::Integer(dim)), &dims),
            ),
        }
    }

    /// `ArrayLen(Array, Dimension)` with a dimension that is not a constant (assumption `arraylen-runtime-dimension`, al-runner
    /// issue 10152 and its repro; corpus PR 1881, collections/ArrayLenRuntimeDim.al): an Integer dimension, or one typed Decimal
    /// (`Abs(-3)`, an Integer when the call runs; the native refuses a Decimal value), of an array
    /// variable that is a local, a global, or a parameter of one dimension. A parameter of one dimension answers the length
    /// of the caller's array, as `ArrayLen(A)` does (types/W7VarArray.al); a parameter of more dimensions is refused, as
    /// the shape of the caller's array is not measured.
    fn runtime_dimension(
        &mut self,
        id: &str,
        arg: &SyntaxNode,
        dims: &[u32],
        d: &SyntaxNode,
        dim: ir::Expr,
    ) -> L<ir::Expr> {
        let dim_ty = self.ty_of(d);
        if !matches!(dim_ty, Ty::Integer | Ty::Decimal) {
            return Err(format!(
                "ArrayLen with a dimension of type {dim_ty} that is not a constant"
            ));
        }
        if arg.kind() != SyntaxKind::NameRef {
            return Err("ArrayLen of an array that is not a variable, with a dimension that is not a constant".into());
        }
        let place = self.place(arg)?;
        let parameter = matches!(place, ir::Place::Local(i) if i < self.var_params.len());
        let args = match (dims, &place) {
            ([_], ir::Place::Local(_) | ir::Place::Global(_)) => vec![ir::Arg::Value(dim), ir::Arg::Ref(place)],
            (_, ir::Place::Local(_) | ir::Place::Global(_)) if !parameter => dimension_and_lengths(dim, dims),
            _ => {
                return Err(format!(
                    "ArrayLen of `{}` with a dimension that is not a constant: a multi-dimensional parameter or an array of \
                     another kind of variable",
                    arg.text()
                ));
            }
        };
        self.assume(al_builtins::assumptions::Assumption::ArrayLenRuntimeDimension);
        builtin(id, args)
    }
}

/// The arguments of a call that picks a dimension of a declared shape: the dimension, then the length of each dimension.
fn dimension_and_lengths(dim: ir::Expr, dims: &[u32]) -> Vec<ir::Arg> {
    std::iter::once(ir::Arg::Value(dim))
        .chain(
            dims.iter()
                .map(|n| ir::Arg::Value(ir::Expr::Const(ir::Const::Integer(*n as i32)))),
        )
        .collect()
}

fn builtin(id: &str, args: Vec<ir::Arg>) -> L<ir::Expr> {
    Ok(ir::Expr::Builtin {
        id: super::call::builtin_id(id)?,
        receiver: None,
        args,
        ret_used: true,
    })
}
