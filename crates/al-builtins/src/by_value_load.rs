//! Whether the loaded fields of a by-value record copy rest on assumption `by-value-record-copy` ([`ByValueLoad`]).

/// Whether the loaded fields of a by-value copy are other ones than without assumption `by-value-record-copy`. AL sees that
/// through `AreFieldsLoaded` alone, which records the assumption. The callee's own `SetLoadFields` ends it.
#[derive(Clone, Copy, PartialEq, Eq, Debug, Default)]
pub enum ByValueLoad {
    /// They are the same.
    #[default]
    Same,
    /// The copy did not take its caller's `SetLoadFields` request. It holds the caller's loaded fields until its own fetch.
    RequestDropped,
    /// A later subscriber's copy with other loaded fields than the copy of the first one, until its own fetch.
    OtherAsHanded,
    /// The copy fetched a whole row where the caller's request names some fields. Also a copy that is both of the two above:
    /// its loaded fields are other ones as handed and after its own fetch.
    OtherSinceFetch,
}

impl ByValueLoad {
    /// After the copy did not take its caller's `SetLoadFields` request.
    pub fn after_request_dropped(self) -> ByValueLoad {
        match self {
            ByValueLoad::Same | ByValueLoad::RequestDropped => ByValueLoad::RequestDropped,
            ByValueLoad::OtherAsHanded | ByValueLoad::OtherSinceFetch => ByValueLoad::OtherSinceFetch,
        }
    }

    /// After the copy fetched a whole row.
    pub fn after_full_fetch(self) -> ByValueLoad {
        match self {
            ByValueLoad::Same | ByValueLoad::OtherAsHanded => ByValueLoad::Same,
            ByValueLoad::RequestDropped | ByValueLoad::OtherSinceFetch => ByValueLoad::OtherSinceFetch,
        }
    }

    /// `AreFieldsLoaded` can answer otherwise than without the assumption.
    pub fn answers_differ(self) -> bool {
        matches!(self, ByValueLoad::OtherAsHanded | ByValueLoad::OtherSinceFetch)
    }
}
