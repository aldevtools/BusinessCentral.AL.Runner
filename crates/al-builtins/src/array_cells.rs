//! The cells of an array value (`Value::Array`): its elements, row-major, and the length of each of its dimensions.
//!
//! An array keeps the shape it was made with: a parameter declared `array[3, 4]` that the caller passed an `array[4, 3]`
//! holds the caller's array, and `ArrayLen` of it answers the caller's shape (assumption `arraylen-runtime-dimension`,
//! corpus PR 1881, collections/ArrayLenShapes.al ArrayLen_Param2D_Var_Transposed); `M[i, j]` indexes it by that shape
//! (al-vm `Session::caller_shape`, assumption `array-param-caller-shape-index`, corpus PR 1900). Entry point: [`ArrayCells`].
use crate::value::Value;

/// The elements of an array and its dimensions. Derefs to the elements, so code that reads or writes elements does not
/// see the shape.
#[derive(Debug, Clone, Default)]
pub struct ArrayCells {
    items: Vec<Value>,
    dims: Box<[u32]>,
}

impl ArrayCells {
    /// An array of the shape `dims`, whose element count is the product of `dims`.
    pub fn shaped(items: Vec<Value>, dims: &[u32]) -> Self {
        debug_assert_eq!(items.len(), dims.iter().map(|d| *d as usize).product::<usize>());
        ArrayCells {
            items,
            dims: dims.into(),
        }
    }

    /// An array value (`Value::Array`) of the shape `dims`.
    pub fn shaped_value(items: Vec<Value>, dims: &[u32]) -> Value {
        Value::Array(std::rc::Rc::new(std::cell::RefCell::new(Self::shaped(items, dims))))
    }

    /// The length of each dimension, or `None` when the elements no longer fill the shape.
    pub fn dims(&self) -> Option<&[u32]> {
        let filled = self.dims.iter().map(|d| *d as usize).product::<usize>() == self.items.len();
        filled.then_some(&*self.dims)
    }

    /// The shape a parameter declared with `declared` (two or more dimensions) holds when the caller passed this array: the
    /// array's own shape, when it has the same number of dimensions and the same number of cells (corpus PR 1900,
    /// collections/ArrayParamIndex2D.al and ArrayParamIndex3D.al; PR 1881 collections/ArrayLenShapes.al
    /// ArrayLen_Param2D_Var_Transposed, ArrayLen_Param3D_Var_Reshaped). The rule reads no rank: the cells of two and of three
    /// dimensions follow it alike, and it is served for every rank from two (a one-dimensional parameter is the other measured
    /// shape, ArrayLen_OneDimParam_SmallerArgument, and answers by its own length). `None` for every other shape: another
    /// number of dimensions or of cells is not measured and keeps the declared one. The one owner of this condition, for indexing (`Session::caller_shape`) and for `ArrayLen`.
    pub fn measured_caller_shape(&self, declared: &[u32]) -> Option<&[u32]> {
        let own = self.dims()?;
        let same_cells = self.items.len() == declared.iter().map(|d| *d as usize).product::<usize>();
        (declared.len() >= 2 && own.len() == declared.len() && same_cells).then_some(own)
    }

    /// The same shape with other elements, one for each element (a copy).
    pub fn with_items(&self, items: Vec<Value>) -> Self {
        ArrayCells {
            items,
            dims: self.dims.clone(),
        }
    }
}

/// An array of one dimension.
impl From<Vec<Value>> for ArrayCells {
    fn from(items: Vec<Value>) -> Self {
        let dims = Box::new([items.len() as u32]);
        ArrayCells { items, dims }
    }
}

impl std::ops::Deref for ArrayCells {
    type Target = Vec<Value>;
    fn deref(&self) -> &Vec<Value> {
        &self.items
    }
}

impl std::ops::DerefMut for ArrayCells {
    fn deref_mut(&mut self) -> &mut Vec<Value> {
        &mut self.items
    }
}

impl<'a> IntoIterator for &'a ArrayCells {
    type Item = &'a Value;
    type IntoIter = std::slice::Iter<'a, Value>;
    fn into_iter(self) -> Self::IntoIter {
        self.items.iter()
    }
}
