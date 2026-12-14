//! Which elements of an import document that declare a default namespace (`xmlns="uri"`) below the prefixed root of a
//! `Prefixed` port (`prefixed_import::layout`) the import answers like BC. Entry: `measured`.
//!
//! The cells are the probe of corpus PR 2263 (tests/al-language/xmlports/import/XpDefaultNsShapes.al, xmlports 62870 to
//! 62882; 279 tests, identical on BC 27.5, 28.5 and 29.0), served through the assumption `xmlport-prefixed-import` until a
//! bump pins the file. `measured` is the one gate: a port class (`PORTS`), then a table cell (`table_cell`) or a field cell
//! (`field_cell`). A document with a default-namespace element outside these cells keeps main's answer
//! (`prefixed_import::walk_tree` returns `None`). What the served documents answer is `Sequence::accept`
//! (`default_ns_in_port_uri`) and, for UseLax, `walk_tree`.

use super::*;
use al_builtins::xmlport::Node;

/// The namespaces of the probe ports (`Namespaces = p = 'urn:xp', q = 'urn:xq'`) and the one other namespace its documents use.
const XP: &str = "urn:xp";
const XQ: &str = "urn:xq";
const OTHER: &str = "urn:z";

/// A port the probe measured: UseLax, the number of namespace pairs (of different uris, each used by the root, the table
/// element or a field element), the range of field elements, the number of nodes with MinOccurs = Zero (below the
/// root), and whether every node has an XmlName of its own.
struct PortClass {
    use_lax: bool,
    pairs: usize,
    fields: (usize, usize),
    min_zero: usize,
    xml_names: bool,
}

/// XpDefaultNsShapes.al: "LT XpD Base3", "P1", "P2", "P4" (1 to 4 field elements); "MzTable", "MzCode", "MzName", "MzQty"
/// (MinOccurs = Zero on the table element or on one of the three field elements); "XmlNm" (XmlName on every node); "TwoA",
/// "TwoB", "TwoC" (two pairs); "Lax3" (UseLax).
const PORTS: [PortClass; 5] = [
    PortClass {
        use_lax: false,
        pairs: 1,
        fields: (1, 4),
        min_zero: 0,
        xml_names: false,
    },
    PortClass {
        use_lax: false,
        pairs: 1,
        fields: (3, 3),
        min_zero: 1,
        xml_names: false,
    },
    PortClass {
        use_lax: false,
        pairs: 1,
        fields: (3, 3),
        min_zero: 0,
        xml_names: true,
    },
    PortClass {
        use_lax: false,
        pairs: 2,
        fields: (3, 3),
        min_zero: 0,
        xml_names: false,
    },
    PortClass {
        use_lax: true,
        pairs: 1,
        fields: (3, 3),
        min_zero: 0,
        xml_names: false,
    },
];

/// Where an element stands in the document.
#[derive(Clone, Copy)]
pub(super) struct At<'a> {
    /// Below the root: 1 for a row, 2 for an element of a row.
    pub(super) depth: usize,
    /// The row an element of a row is in.
    pub(super) row: Option<&'a Elem>,
    /// No row follows the row the element is, or is in (every probe document ends with it).
    pub(super) last_row: bool,
}

/// A measured port, read from its nodes.
struct Port<'a> {
    xp: &'a ir::XmlPort,
    table: &'a ir::XmlNode,
    fields: Vec<&'a ir::XmlNode>,
    /// The cells of the probe where the first field element of a row stands unprefixed (the one-pair port of the first class).
    plain_siblings: bool,
}

/// Whether element `e` (written without a prefix and with an `xmlns` attribute) at `at` is one of the cells the probe measured.
pub(super) fn measured(xp: &ir::XmlPort, e: &Elem, at: At) -> bool {
    let Some(d) = e.attr("xmlns").filter(|d| !d.is_empty()) else {
        return false;
    };
    // The measured elements carry the declaration only, and the document ends with their row.
    if e.attrs.len() != 1 || !at.last_row {
        return false;
    }
    let Some(port) = Port::of(xp) else {
        return false;
    };
    match at.depth {
        1 => port.table_cell(e, d),
        2 => at.row.is_some_and(|row| port.field_cell(row, e, d)),
        _ => false,
    }
}

impl<'a> Port<'a> {
    fn of(xp: &'a ir::XmlPort) -> Option<Port<'a>> {
        let [root, table, fields @ ..] = &xp.nodes[..] else {
            return None;
        };
        let uri_of = |n: &ir::XmlNode| {
            let p = n.ns_prefix.as_deref()?;
            xp.namespaces.iter().find(|(q, _)| q == p).map(|(_, u)| u.as_str())
        };
        let mut port_uris: Vec<&str> = xp.namespaces.iter().map(|(_, u)| u.as_str()).collect();
        port_uris.sort_unstable();
        let mut used: Vec<&str> = [root, table]
            .into_iter()
            .chain(fields)
            .map(|n| uri_of(n))
            .collect::<Option<_>>()?;
        used.sort_unstable();
        used.dedup();
        let shape = root.kind == ir::XmlNodeKind::Text
            && !root.min_zero
            && table.kind == ir::XmlNodeKind::Table
            && table.parent == Some(0)
            && !fields.is_empty()
            && fields
                .iter()
                .all(|f| f.kind == ir::XmlNodeKind::Field && f.parent == Some(1));
        // The probe's namespaces only, each pair of its own uri, the root in `urn:xp`.
        let uris = used == port_uris && port_uris.iter().all(|u| *u == XP || *u == XQ) && uri_of(root) == Some(XP);
        let min_zero = xp.nodes[1..].iter().filter(|n| n.min_zero).count();
        let named = xp.nodes.iter().filter(|n| n.xml_name != n.name).count();
        let xml_names = match named {
            0 => false,
            n if n == xp.nodes.len() => true,
            _ => return None,
        };
        let class = PORTS.iter().find(|c| {
            c.use_lax == xp.use_lax
                && c.pairs == port_uris.len()
                && (c.fields.0..=c.fields.1).contains(&fields.len())
                && c.min_zero == min_zero
                && c.xml_names == xml_names
        })?;
        (shape && uris).then_some(Port {
            xp,
            table,
            fields: fields.iter().collect(),
            plain_siblings: class.pairs == 1 && !class.use_lax && class.min_zero == 0 && !class.xml_names,
        })
    }

    /// The uri of a node's prefix; every node of a measured port has one.
    fn uri(&self, n: &ir::XmlNode) -> &'a str {
        let p = n.ns_prefix.as_deref().unwrap_or_default();
        self.xp
            .namespaces
            .iter()
            .find(|(q, _)| q == p)
            .map_or("", |(_, u)| u.as_str())
    }

    /// The row element as the document writes it: the table element with its prefix.
    fn row_name(&self) -> String {
        format!(
            "{}:{}",
            self.table.ns_prefix.as_deref().unwrap_or_default(),
            self.table.xml_name
        )
    }

    /// A field element as the document writes it with its prefix.
    fn prefixed_name(f: &ir::XmlNode) -> String {
        format!("{}:{}", f.ns_prefix.as_deref().unwrap_or_default(), f.xml_name)
    }

    /// Whether `row` holds the port's field elements once each, in order, each with no attribute and no element below it, all
    /// written plain or all with the port's prefix (a table element in a default namespace: `Base3_T0_plain`, `Base3_T0_p`).
    fn plain_or_prefixed_fields(&self, row: &Elem) -> bool {
        let names: Vec<&str> = row.elements().map(|c| c.name.as_str()).collect();
        let plain = self.fields.iter().map(|f| f.xml_name.clone());
        let prefixed = self.fields.iter().map(|f| Self::prefixed_name(f));
        row.children.iter().all(|c| matches!(c, Node::Elem(_)))
            && row
                .elements()
                .all(|c| c.attrs.is_empty() && c.elements().next().is_none())
            && (names
                .iter()
                .copied()
                .eq(plain.clone().collect::<Vec<_>>().iter().map(String::as_str))
                || names
                    .iter()
                    .copied()
                    .eq(prefixed.collect::<Vec<_>>().iter().map(String::as_str)))
    }

    /// The table element `e` with the default namespace `d` (XpDefaultNsShapes.al, cells `T<rows>_plain`, `T<rows>_p`, `T<rows>_z`,
    /// `T<rows>_plain_xp`, `T<rows>_p_xp`): in its own uri, or (table element in `urn:xq`) in `urn:xp`, holding the field
    /// elements all plain or all prefixed; in `urn:z` the element is empty.
    fn table_cell(&self, e: &Elem, d: &str) -> bool {
        let t = self.uri(self.table);
        if e.name != self.table.xml_name {
            return false;
        }
        match d {
            _ if d == t || (d == XP && t == XQ) => self.plain_or_prefixed_fields(e),
            OTHER => e.children.is_empty(),
            _ => false,
        }
    }

    /// The field element `e` with the default namespace `d`, in `row` (cells `F<field>_r<rows>`, `F<field>_<uri>_r<rows>`,
    /// `F2_sib<fields>_r<rows>`): the namespace is one of the port's and the row is the port's own with the other field elements
    /// prefixed (a field element before the second, or after it, plain too in a one-pair port, cells `F2_sib*`). A field
    /// element in the root's namespace below a table element of another prefix is another layout (`Layout::FieldInRootNs`).
    fn field_cell(&self, row: &Elem, e: &Elem, d: &str) -> bool {
        let held = row.name == self.row_name()
            && row.attrs.is_empty()
            && row.children.len() == self.fields.len()
            && row.children.iter().all(|c| matches!(c, Node::Elem(_)));
        let Some(k) = self.fields.iter().position(|f| f.xml_name == e.name) else {
            return false;
        };
        let siblings = row.elements().zip(&self.fields).enumerate().all(|(j, (c, f))| {
            let plain = self.plain_siblings && k == 1 && c.name == f.xml_name;
            j == k
                || (c.attrs.is_empty() && c.elements().next().is_none() && (c.name == Self::prefixed_name(f) || plain))
        });
        let port_uri = self.xp.namespaces.iter().any(|(_, v)| v == d);
        held && siblings && e.elements().next().is_none() && port_uri
    }
}
