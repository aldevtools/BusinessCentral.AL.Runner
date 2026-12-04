//! `ArrayLen(Array[, Dimension])`: the shape of a variable or a procedure result comes from its declared type; a parameter
//! holds the caller's array, whose own shape answers (`ArrayCells` in al-builtins). Entry point: `array_len`.
//!
//! A one-dimensional array without a dimension is measured when the call runs; a constant dimension of a variable or a
//! procedure result folds to the declared length; a dimension of a parameter, and a dimension that is not a constant, are
//! evaluated when the call runs. Every call that is not folded lowers to `System.ArrayLen#1` with one of the argument
//! shapes `native::strings::array_len` reads.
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
        let Some(d) = args.get(1) else {
            // Without a dimension the total number of elements
            // (streams/TestStreamsRuntimeContracts.al:ArrayLen_MultiDimensional_WithAndWithoutDimension).
            let total: u32 = dims.iter().product();
            return Ok(ir::Expr::Const(ir::Const::Integer(total as i32)));
        };
        let dim = self.expr(d)?;
        // A parameter holds the caller's array, and the caller's shape answers, for a constant dimension as for one that
        // is not (collections/ArrayLenShapes.al ArrayLen_Param2D_Var_Transposed `const d1`, assumption
        // `arraylen-runtime-dimension`; the native notes the assumption when the shapes differ).
        if let ir::Expr::Const(ir::Const::Integer(_)) = dim
            && let Some(place) = self.array_parameter(arg)?
        {
            return builtin(id, dimension_array_and_lengths(dim, ir::Arg::Ref(place), &dims));
        }
        let ir::Expr::Const(ir::Const::Integer(k)) = dim else {
            return self.runtime_dimension(id, arg, &dims, d, dim);
        };
        match k
            .checked_sub(1)
            .and_then(|k| usize::try_from(k).ok())
            .and_then(|k| dims.get(k))
        {
            Some(n) => Ok(ir::Expr::Const(ir::Const::Integer(*n as i32))),
            // A dimension outside the array raises when the call runs (collections/Arrays.al:ArrayLen_Values
            // `dim 3 of 2d`, `dim 0`).
            None => builtin(id, dimension_and_lengths(dim, &dims)),
        }
    }

    /// The place of `arg` when it names a parameter of the routine (`var` or by value).
    fn array_parameter(&mut self, arg: &SyntaxNode) -> L<Option<ir::Place>> {
        if arg.kind() != SyntaxKind::NameRef {
            return Ok(None);
        }
        Ok(match self.place(arg)? {
            place @ ir::Place::Local(i) if i < self.var_params.len() => Some(place),
            _ => None,
        })
    }

    /// `ArrayLen(Array, Dimension)` with a dimension that is not a constant Integer (assumption `arraylen-runtime-dimension`,
    /// al-runner issue 10152; corpus PR 1881, collections/ArrayLenRuntimeDim.al and ArrayLenShapes.al): a dimension of type
    /// Integer, BigInteger, Char, Option, Enum or Decimal (ArrayLenShapes.al ArrayLen_DimType_*; a constant `2.0`, `2L` or
    /// enum value too), of an array that is a variable (a local, a global or a parameter, ArrayLen_Param2D_*,
    /// ArrayLen_Param3D_*) or a procedure result (ArrayLen_Result1D, ArrayLen_Result2D), evaluated when the call runs.
    /// A Boolean or a Text dimension does not compile (check/builtin_args.rs, must-not-compile 3961).
    fn runtime_dimension(
        &mut self,
        id: &str,
        arg: &SyntaxNode,
        dims: &[u32],
        d: &SyntaxNode,
        dim: ir::Expr,
    ) -> L<ir::Expr> {
        let dim_ty = self.ty_of(d);
        if !matches!(
            dim_ty,
            Ty::Integer | Ty::BigInteger | Ty::Decimal | Ty::Char | Ty::Option(_) | Ty::Enum(_)
        ) {
            return Err(format!(
                "ArrayLen with a dimension of type {dim_ty} that is not a constant"
            ));
        }
        let array = match arg.kind() {
            SyntaxKind::NameRef => match self.place(arg)? {
                place @ (ir::Place::Local(_) | ir::Place::Global(_)) => ir::Arg::Ref(place),
                _ => return Err(format!("ArrayLen of `{}` with a dimension that is not a constant", arg.text())),
            },
            SyntaxKind::CallExpr => ir::Arg::Value(self.expr(arg)?),
            _ => return Err("ArrayLen of an array that is neither a variable nor a procedure result, with a dimension that is not a constant".into()),
        };
        self.assume(al_builtins::assumptions::Assumption::ArrayLenRuntimeDimension);
        builtin(id, dimension_array_and_lengths(dim, array, dims))
    }
}

/// The arguments of a call that picks a dimension of a declared shape: the dimension, then the length of each dimension.
fn dimension_and_lengths(dim: ir::Expr, dims: &[u32]) -> Vec<ir::Arg> {
    std::iter::once(ir::Arg::Value(dim)).chain(lengths(dims)).collect()
}

/// The arguments of a call that picks a dimension of the array's own shape: the dimension, the array, then the declared
/// length of each dimension.
fn dimension_array_and_lengths(dim: ir::Expr, array: ir::Arg, dims: &[u32]) -> Vec<ir::Arg> {
    [ir::Arg::Value(dim), array].into_iter().chain(lengths(dims)).collect()
}

fn lengths(dims: &[u32]) -> impl Iterator<Item = ir::Arg> + '_ {
    dims.iter()
        .map(|n| ir::Arg::Value(ir::Expr::Const(ir::Const::Integer(*n as i32))))
}

fn builtin(id: &str, args: Vec<ir::Arg>) -> L<ir::Expr> {
    Ok(ir::Expr::Builtin {
        id: super::call::builtin_id(id)?,
        receiver: None,
        args,
        ret_used: true,
    })
}
