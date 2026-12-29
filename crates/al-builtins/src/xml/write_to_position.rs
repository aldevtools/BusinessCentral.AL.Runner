//! Where `WriteTo(OutStream)` without XmlWriteOptions writes and where it leaves the stream, as the corpus measured it
//! (pinned, tests/al-language/xml/xml/XmlWriteToStreamWriters.al, codeunits 77584 "XML WriteTo Written
//! Stream" and 77585 "XML WriteTo Encodings", the same values on BC 27.5, 28.5 and 29.0, through every OutStream encoding):
//! - the bytes go to the stream's position, over what is there, in UTF-8 whatever the OutStream's encoding (ISO-8859-1 for a
//!   document that declares it);
//! - a byte order mark comes first only at position 0, never for an XmlAttribute or an ISO-8859-1 document;
//! - the position does not move, so a later WriteText writes over the XML, except: an XmlAttribute moves it past its bytes,
//!   and a document with a declaration of its own moves it past the mark, the declaration and its line end.
//!
//! Only for the receivers ([`measured_receiver`]) and stream histories ([`measured_history`]) those cells measured; every
//! other WriteTo keeps main's write, from main's position or refused where main's state is not there ([`before_main_write`]).

use super::declared_encoding::{Declared, DeclaredEncoding, measured_declaration, pinned_bytes};
use super::*;
use crate::assumptions::{Assumption, assume};

/// The UTF-8 byte order mark `WriteTo(OutStream)` writes first at position 0.
pub(super) const UTF8_MARK: &[u8] = &[0xEF, 0xBB, 0xBF];

/// The documents 77583-77586 measured, as the [`Written`] form they write: one root element, without a declaration (form 2),
/// with `XmlDeclaration.Create('1.0', 'utf-8', '')` (`DeclarationUtf8_*`) or `XmlDeclaration.Create('1.0', 'iso-8859-1', '')`
/// (`DeclarationLatin1_*`); or without a declaration, a processing instruction and then the root element (77586 form 31,
/// XmlWriteToStreamReceivers.al:380).
pub(super) fn document_form(h: &Handle) -> Option<Written> {
    let (decl, kids) = with(h, |d| match d {
        XData::Document { decl, children } => Some((decl.clone(), children.clone())),
        _ => None,
    })?;
    let shape: Vec<&str> = kids.iter().map(kind).collect();
    match (shape.as_slice(), decl) {
        (["XmlElement"], None) => Some(Written::Document),
        (["XmlProcessingInstruction", "XmlElement"], None) => Some(Written::PiFirstDocument),
        (["XmlElement"], Some(decl)) => with(&decl, |d| match d {
            XData::Declaration {
                version,
                encoding,
                standalone,
                explicit: true,
            } if (version.as_str(), standalone.as_str()) == ("1.0", "") => match encoding.as_str() {
                "utf-8" => Some(Written::DeclaredDocument),
                "iso-8859-1" => Some(Written::Latin1Document),
                _ => None,
            },
            _ => None,
        }),
        _ => None,
    }
}

/// The AL type `WriteTo(OutStream)` is called on: the node's own type, or XmlNode holding it.
#[derive(Clone, Copy, PartialEq)]
pub(super) enum Receiver {
    Own,
    Node,
}

impl Receiver {
    pub(super) fn of(r: &Option<&mut Value>) -> Receiver {
        match r {
            Some(Value::Library(name, _)) if name.as_str() == "XmlNode" => Receiver::Node,
            _ => Receiver::Own,
        }
    }
}

/// What the node `h` writes, when it is a receiver 77583-77586 measured: an XmlElement, XmlText, XmlComment, XmlCData,
/// XmlProcessingInstruction or XmlAttribute, through its own type or an XmlNode (77586 forms 21-24, 32, 33: an XmlNode gives
/// the bytes and error of the node's own type, XmlWriteToStreamReceivers.al:243-:276); a document of [`document_form`]
/// through its own type; through an XmlNode only the document without a declaration (form 25, :281).
fn measured_receiver(recv: Receiver, h: &Handle) -> Option<Written> {
    match (recv, kind(h)) {
        (_, "XmlElement") => Some(Written::Element),
        (_, "XmlText") => Some(Written::Text),
        (_, "XmlComment") => Some(Written::Comment),
        (_, "XmlCData") => Some(Written::CData),
        (_, "XmlProcessingInstruction") => Some(Written::Pi),
        (_, "XmlAttribute") => Some(Written::Attribute),
        (Receiver::Own, "XmlDocument") => document_form(h),
        (Receiver::Node, "XmlDocument") => document_form(h).filter(|w| *w == Written::Document),
        _ => None,
    }
}

/// What one `WriteTo(OutStream)` wrote at the stream's position: the kind of node, a document by its form ([`document_form`]).
#[derive(Clone, Copy, PartialEq, Debug)]
#[repr(u8)]
pub(super) enum Written {
    Element = 1,
    Document,
    DeclaredDocument,
    Latin1Document,
    PiFirstDocument,
    Text,
    Comment,
    CData,
    Pi,
    Attribute,
}

/// One `WriteTo` call: what it writes, and the AL type it is called on.
type Call = (Written, Receiver);

/// The (first, second) pairs of two `WriteTo` calls into one fresh stream that 77587 "XML WriteTo Twice" measured, each valid
/// then valid and valid then with U+0001 (XmlWriteToStreamReceivers.al:468-:586): through the own types (forms 1, 2, 4-8),
/// and through an XmlNode the element after the element, the element twice, the attribute twice and the comment twice (forms
/// 3, 21, 22).
fn measured_pair(first: Call, now: Call) -> bool {
    use Receiver::*;
    use Written::*;
    const OWN: &[(Written, Written)] = &[
        (Document, Document),
        (Document, Element),
        (Element, Document),
        (Element, Element),
        (Attribute, Attribute),
        (Attribute, Element),
        (Element, Attribute),
        (Comment, Comment),
        (CData, CData),
        (Pi, Pi),
        (Text, Text),
        (Text, Document),
        (Document, Text),
        (Pi, Element),
    ];
    const NODE: &[(Call, Call)] = &[
        ((Element, Own), (Element, Node)),
        ((Element, Node), (Element, Node)),
        ((Attribute, Node), (Attribute, Node)),
        ((Comment, Node), (Comment, Node)),
    ];
    match (first.1, now.1) {
        (Own, Own) => OWN.contains(&(first.0, now.0)),
        _ => NODE.contains(&(first, now)),
    }
}

/// Whether the buffer behind the OutStream has a history 77583-77587 measured for a `WriteTo` of `now` through `recv`
/// (`stops`: it stops at U+0001): one `CreateOutStream` on it, when it was empty (a new Temp Blob), then the stream's own
/// writes, and
/// - no XML `WriteTo` into it before; or
/// - one valid `WriteTo` at the position into the empty stream ([`write_at_position`]) and nothing written since, of a pair
///   of [`measured_pair`] (77587); or
/// - one `WriteTo` of the same form through the same AL type that stopped in the empty stream, then one `WriteText` of the
///   default encoding (XmlWriteToStreamWriters.al:183, XmlWriteToStreamReceivers.al:194), then this one valid (:185, :196
///   ` valid=`).
fn measured_history(b: &crate::stream::BlobBuf, now: Written, recv: Receiver, stops: bool) -> bool {
    let h = &b.line_breaks;
    let since = (b.content_edits, h.default_text_writes());
    let earlier = match (h.xml_write_tos, h.xml_last) {
        (0, _) => true,
        (1, Some(l)) => {
            let first = (
                written_from(l.kind),
                if l.node { Receiver::Node } else { Receiver::Own },
            );
            let nothing_since = (since, l.fresh, l.stopped) == ((l.edits, l.texts), true, false)
                && first.0.is_some_and(|w| measured_pair((w, first.1), (now, recv)));
            let text_since = (since, l.fresh, l.stopped, stops)
                == ((l.edits.wrapping_add(1), l.texts + 1), true, true, false)
                && first == (Some(now), recv);
            nothing_since || text_since
        }
        _ => false,
    };
    (h.out_opens(), h.empty_opens, earlier) == (1, 1, true)
}

/// The [`Written`] a history records as `kind`, `None` for one no measured history holds.
fn written_from(kind: u8) -> Option<Written> {
    use Written::*;
    [
        Element,
        Document,
        DeclaredDocument,
        Latin1Document,
        PiFirstDocument,
        Text,
        Comment,
        CData,
        Pi,
        Attribute,
    ]
    .into_iter()
    .find(|w| *w as u8 == kind)
}

/// One `WriteTo(OutStream)` of an XML node that wrote at the stream's position or stopped ([`note_write_to`]).
#[derive(Clone)]
pub(super) struct Placed {
    written: Written,
    recv: Receiver,
    stopped: bool,
    /// The buffer was empty and the position 0 before it.
    fresh: bool,
    /// Where it left the position.
    pos: usize,
    /// Where main's write would have left the position, when main's write, from the state before, gives the same bytes.
    main_pos: Option<usize>,
    /// The bytes main's write would have left in the buffer, the position 0, when it stopped and main's write gives other
    /// bytes from the same state ([`main_after_stop`]).
    main_bytes: Option<Vec<u8>>,
}

/// Records one `WriteTo(OutStream)` of an XML node into `stream`, whatever it wrote or raised (every caller, after it ran):
/// `placed`, or `None` for main's write. `whole`: what main writes, for a node that stopped where `stream_after_stop` says
/// what the next write does, and whether main's write carries the position the Blob's streams share.
pub(super) fn note_write_to(stream: &Value, placed: Option<Placed>, whole: Option<(String, bool)>) {
    if let Ok((b, _)) = crate::stream::out_buf(Some(&mut stream.clone())) {
        let mut buf = b.borrow_mut();
        let (edits, texts) = (buf.content_edits, buf.line_breaks.default_text_writes());
        let differs = placed.as_ref().is_some_and(|p| p.main_pos != Some(p.pos));
        let main_bytes = placed.as_ref().and_then(|p| p.main_bytes.clone());
        let last = placed.map(|p| crate::stream_line_breaks::XmlLastWrite {
            kind: p.written as u8,
            node: p.recv == Receiver::Node,
            stopped: p.stopped,
            fresh: p.fresh,
            main_pos: p.main_pos.and_then(|n| u32::try_from(n).ok()),
            edits,
            texts,
        });
        buf.line_breaks.note_xml_write_to(last, differs, main_bytes);
        if let Some((text, shares)) = whole {
            crate::stream_after_stop::note(&mut buf, &[UTF8_MARK, text.as_bytes()].concat(), shares);
        }
    }
}

/// Before main's write of a `WriteTo(OutStream)` that `write_to_position` does not serve, right after a `WriteTo` it served or
/// stopped, main's write runs on main's state:
/// - after one that left the bytes main's write gives but another position, the position goes where main's write left it
///   (an XmlAttribute: 0; a document or element: past its bytes);
/// - after a text, comment, CDATA or processing instruction that stopped in an empty stream ([`main_after_stop`]), the buffer
///   holds the bytes main's write left and the position is 0.
///
/// Right after any other that left other bytes than main's (an element or document that stopped, a stop or write into a stream
/// that was not empty), main's state is not there: refused. Main's bytes after an element's stop are wrong for BC (77583
/// `element`, XmlWriteToStreamWriters.al:206: 26 bytes, main 37). Once something else was written since, the stream keeps its
/// position ([`refuse_append_after_position_write`]).
pub(super) fn before_main_write(stream: &Value) -> Result<(), Signal> {
    let (b, _) = crate::stream::out_buf(Some(&mut stream.clone()))?;
    crate::stream_borrowed::to_mains_place(&b)?;
    let mut buf = b.borrow_mut();
    crate::stream_after_stop::put_main_back(&mut buf);
    let since = (buf.content_edits, buf.line_breaks.default_text_writes());
    let Some(l) = buf.line_breaks.xml_last else {
        return Ok(());
    };
    let right_after = (since, buf.line_breaks.xml_differs_from_main) == ((l.edits, l.texts), true);
    match (right_after, l.main_pos, buf.line_breaks.xml_main_after_stop.take()) {
        (false, _, _) => Ok(()),
        (true, Some(p), _) => {
            buf.write_pos = p as usize;
            buf.line_breaks.xml_differs_from_main = false;
            Ok(())
        }
        (true, None, Some(main)) => {
            buf.line_breaks.xml_differs_from_main = false;
            drop(buf);
            crate::stream_line_breaks::replace_bytes(&b, &main);
            b.borrow_mut().write_pos = 0;
            Ok(())
        }
        (true, None, None) => unsupported(
            "WriteTo(OutStream) right after a WriteTo that stopped at a character or wrote into a stream that held bytes (not measured)",
        ),
    }
}

/// What main's write leaves in the buffer for a `WriteTo(OutStream)` of `h` without XmlWriteOptions that stopped, written as
/// `w`, in an empty buffer at position 0 (`fresh`): a text, comment, CDATA or processing instruction writes its mark and all
/// of its text there, the position 0 (`write_to.rs`, `kept_of_unwritable`: written whole, rewinding). `None` for every other.
fn main_after_stop(h: &Handle, w: Written, fresh: bool) -> Result<Option<Vec<u8>>, Signal> {
    use Written::*;
    if !(fresh && matches!(w, Text | Comment | CData | Pi)) {
        return Ok(None);
    }
    let mut bytes = UTF8_MARK.to_vec();
    bytes.extend_from_slice(serialize_with(h, true)?.as_bytes());
    Ok(Some(bytes))
}

/// Main appends a document or an element at the stream's position. After a `WriteTo` that left another state than main's
/// ([`note_write_to`]) and something written since, that position is the one 77583-77587 measured, not main's, and what a
/// later `WriteTo` outside [`measured_history`] does there is not measured: refused.
pub(super) fn refuse_append_after_position_write(stream: &Value) -> Result<(), Signal> {
    let (b, _) = crate::stream::out_buf(Some(&mut stream.clone()))?;
    if b.borrow().line_breaks.xml_differs_from_main {
        return unsupported(
            "WriteTo(OutStream) of a document or element into a stream an earlier WriteTo wrote at its position (not measured)",
        );
    }
    Ok(())
}

/// The places of the value with U+0001 77586 measured after `WriteText('abc')` (`prefix bad`, XmlWriteToStreamReceivers.al:211):
/// a comment, CDATA or processing instruction written on its own (through an XmlNode, :246-:276), an XmlAttribute written on its
/// own through an XmlNode (`attribute node prefix bad`, :246: nothing kept, the position stays at 3), a processing instruction in
/// a tree (:355, :369, :383, :399, :406), an attribute of the element written or of the root (:305-:341). The text inside an
/// element (:413) keeps the 1856 path of `write_to.rs` (`Keep::Partial`), which keeps the same bytes.
fn measured_after_text(recv: Receiver, h: &Handle, place: Place) -> bool {
    match place {
        Place::Alone => {
            matches!(kind(h), "XmlComment" | "XmlCData" | "XmlProcessingInstruction")
                || (recv, kind(h)) == (Receiver::Node, "XmlAttribute")
        }
        Place::PiInTree | Place::PiBesideRoot | Place::OwnAttribute => true,
        Place::TextInElement | Place::MarkupInElement | Place::NestedAttribute | Place::OwnNamespace => false,
    }
}

/// What `WriteTo(OutStream)` without XmlWriteOptions keeps of `h` when the check stopped at `bad`, for the shapes 77583-77587
/// measured, the payload U+0001, into an OutStream made without an encoding on an empty Temp Blob: what was written up to the
/// start of the value ([`Unwritable::value_start`]), none of it for an XmlAttribute without a namespace or prefix; in the
/// document with a processing instruction first only the value of that instruction (form 31, :380). The streams:
/// - nothing written (77583, XmlWriteToStreamWriters.al:155-:290; 77586 `Cell` (1), XmlWriteToStreamReceivers.al:186);
/// - one `WriteText('abc')` and nothing else, for the places of [`measured_after_text`] (77586 `prefix bad`);
/// - one valid `WriteTo` of a pair of [`measured_pair`] into the empty stream and nothing since, the value a text inside an
///   element or a node written on its own (77587 `bad second`, XmlWriteToStreamReceivers.al:454).
///
/// The caller writes it with [`write_kept`], records the [`Placed`] and raises the error. `None` for every other shape: the
/// caller's result.
pub(super) fn kept_before_value(
    recv: Receiver,
    h: &Handle,
    stream: &Value,
    bad: &Unwritable,
) -> Result<Option<(String, Placed)>, Signal> {
    let plain_attribute = with(
        h,
        |d| matches!(d, XData::Attribute { prefix, ns, .. } if (prefix.as_str(), ns.as_str()) == ("", "")),
    );
    let Some(w) = measured_receiver(recv, h) else {
        return Ok(None);
    };
    let (value, place) = match (w, &bad.value_start) {
        (Written::Attribute, _) if plain_attribute => (String::new(), Place::Alone),
        // A document without a declaration of its own (77583 `document`, 77586 `document own attr`).
        (
            Written::Element | Written::Text | Written::Comment | Written::CData | Written::Pi | Written::Document,
            Some((value, place)),
        ) => (value.clone(), *place),
        // 77586 `document pi` (:380): the instruction beside the root holds the character.
        (Written::PiFirstDocument, Some((value, Place::PiBesideRoot))) => (value.clone(), Place::PiBesideRoot),
        _ => return Ok(None),
    };
    let (b, enc) = crate::stream::out_buf(Some(&mut stream.clone()))?;
    let buf = b.borrow();
    let again = place == Place::OwnNamespace && crate::stream_after_stop::holds_stop(&buf, enc, &says_utf8(&value));
    let tos = buf.line_breaks.xml_write_tos;
    let fresh = (buf.bytes.len(), buf.write_pos, tos) == (0, 0, 0);
    let after_text = tos == 0
        && buf.line_breaks.one_text_write(buf.content_edits)
        && (buf.bytes.len(), buf.write_pos) == (3, 3)
        && measured_after_text(recv, h, place);
    let second = tos == 1 && matches!(place, Place::Alone | Place::TextInElement);
    let history = again || (fresh || after_text || second) && measured_history(&buf, w, recv, true);
    let measured = (enc, bad.c, history) == (crate::stream::Encoding::MsDos, '\u{1}', true);
    if !measured {
        return Ok(None);
    }
    let empty = (buf.bytes.len(), buf.write_pos) == (0, 0);
    let placed = Placed {
        written: w,
        recv,
        stopped: true,
        fresh: empty,
        pos: buf.write_pos,
        // Main writes all of it, or raises before it writes.
        main_pos: None,
        main_bytes: main_after_stop(h, w, empty)?,
    };
    Ok(Some((value, placed)))
}

/// What `WriteTo(XmlWriteOptions, OutStream)` keeps of a document or element that raises at `bad` (a row of
/// `first_stops`): what was written up to the start of the value, into the stream the corpus measured
/// (corpus:"Xml Invalid Chars Paths", corpus:"Xml Invalid Chars Elem Paths", observation `DocOptStream`): one OutStream made
/// without an encoding on an empty Temp Blob, nothing written, or the same stop once before (`stream_after_stop`). `None` for every other stream, which keeps main's result.
pub(super) fn kept_with_options(stream: &Value, bad: &Unwritable) -> Result<Option<String>, Signal> {
    let (b, enc) = crate::stream::out_buf(Some(&mut stream.clone()))?;
    let kept = bad.value_start.as_ref().map(|(value, _)| says_utf8(value));
    let buf = b.borrow();
    if let Some(kept) = &kept
        && crate::stream_after_stop::holds_stop(&buf, enc, kept)
    {
        return Ok(Some(kept.clone()));
    }
    Ok(kept.filter(|_| is_new_stream(&buf, enc)))
}

/// `WriteTo(OutStream)` of `h` that stops at half of a surrogate pair, `bad`, and raises: writes what was written up to the value,
/// into the only stream that is measured, an OutStream made without an encoding on an empty Temp Blob, nothing written
/// (corpus:"Xml Invalid Chars Elem Paths", observations `stream=`). What is written into the Blob after it is refused, and
/// any look into it unless its bytes are `measured`.
pub(super) fn keep_before_half(h: &Handle, stream: &mut Value, bad: &Unwritable, measured: bool) -> Result<(), Signal> {
    let (b, enc) = crate::stream::out_buf(Some(stream))?;
    let kept = bad.value_start.as_ref().map(|(value, _)| says_utf8(value));
    match kept.filter(|_| is_new_stream(&b.borrow(), enc)) {
        Some(kept) => write_kept(h, stream, &kept)?,
        None => return unsupported("WriteTo of half of a surrogate pair into a stream that is not new (not pinned)"),
    }
    crate::stream_after_stop::note_half(&mut b.borrow_mut(), measured);
    Ok(())
}

/// Whether `buf` is an empty Temp Blob with one OutStream, made without an encoding, into which nothing was written.
fn is_new_stream(buf: &crate::stream::BlobBuf, enc: crate::stream::Encoding) -> bool {
    let opens = (buf.line_breaks.out_opens(), buf.line_breaks.empty_opens);
    let empty = (buf.bytes.len(), buf.write_pos, buf.line_breaks.xml_write_tos);
    (enc, opens, empty) == (crate::stream::Encoding::MsDos, (1, 1), (0, 0, 0))
}

/// Writes `kept`, what [`kept_before_value`] or [`kept_with_options`] kept of `h` (a document's declaration made to say
/// `utf-8` by the caller), at the stream's position: the byte order mark first at position 0, also when `kept` is empty (77583 `xmltext`,
/// XmlWriteToStreamWriters.al:224, and `textnode`: 3 bytes); the position stays (XmlWriteToStreamReceivers.al:17-:20).
/// Nothing for an XmlAttribute (77583 `attribute`).
pub(super) fn write_kept(h: &Handle, stream: &mut Value, kept: &str) -> Result<(), Signal> {
    if kind(h) == "XmlAttribute" {
        return Ok(());
    }
    let (b, enc) = crate::stream::out_buf(Some(stream))?;
    if crate::stream_after_stop::holds_stop(&b.borrow(), enc, kept) {
        // The same stop again writes the same bytes over the held ones (2704 `SameAgain`).
        crate::assumptions::assume(crate::assumptions::Assumption::XmlWriteToAfterStop);
        return Ok(());
    }
    let pos = b.borrow().write_pos;
    let mut bytes = if pos == 0 { UTF8_MARK.to_vec() } else { Vec::new() };
    bytes.extend_from_slice(kept.as_bytes());
    crate::stream::write_bytes(&b, &bytes);
    b.borrow_mut().write_pos = pos;
    Ok(())
}

/// `text` of a document without a declaration, as its bytes in a stream say it.
pub(super) fn says_utf8(text: &str) -> String {
    text.replacen(
        "<?xml version=\"1.0\" encoding=\"utf-16\"?>",
        "<?xml version=\"1.0\" encoding=\"utf-8\"?>",
        1,
    )
}

/// Writes `text` after a stop (`stream_after_stop`, 2704 `Doc`, `DocOpt`, `Element`, `TextThenDocOpt`): a document without a
/// declaration, its only child the root element, or an element without XmlWriteOptions, each through its own type. `false`,
/// nothing written: another node, or no stop before it.
pub(super) fn write_after_stop(
    recv: Receiver,
    h: &Handle,
    with_options: bool,
    stream: &mut Value,
    text: &str,
) -> Result<bool, Signal> {
    let measured = match kind(h) {
        "XmlDocument" => document_form(h) == Some(Written::Document),
        "XmlElement" => !with_options,
        _ => false,
    };
    let (b, enc) = crate::stream::out_buf(Some(stream))?;
    if !(measured && recv == Receiver::Own && crate::stream_after_stop::goes_on(&b.borrow(), enc)) {
        return Ok(false);
    }
    let on_main = [UTF8_MARK, text.as_bytes()].concat();
    crate::stream_after_stop::measured(&b, enc, Some((&on_main, false)), || {
        crate::stream_self_copy::carry(&b, crate::stream_self_copy::After::Written, || {
            let pos = b.borrow().write_pos;
            crate::stream::write_bytes(&b, if pos == 0 { &on_main } else { text.as_bytes() });
            b.borrow_mut().write_pos = pos;
            Ok(true)
        })
    })
}

/// What a document or element writes over the old bytes of `buf` from the stream's position, and the position it leaves the
/// stream at: the one rule for both, the same for a Blob and a File. `lead`: the length of the declaration in `body`
/// ([`declaration_len`]), when the document names an encoding in one of its own.
/// - Without it the bytes stand together and the stream stays where it was (cells `W_N`, `O200_N`, `O200t_N`, `O200_E`).
/// - With it the declaration goes over the old bytes, the root element to the end of the old content or, when that ends before
///   it, right behind the declaration, and the stream stays at the root element. Old bytes between the two stay (`W_P_*`,
///   `O48_P_w1252`: one byte, `O200_*`, `BigN_then_*`).
/// - The stored content of a Blob field read without `CalcFields` is not old content: the record holds none of it, in a database
///   and in a temporary record (`Stored200_*`, `Stored20_*`, `Temporary200_*`, `Temporary20_*`).
fn over_old_bytes(buf: &crate::stream::BlobBuf, mark: &[u8], body: &[u8], lead: Option<usize>) -> (Vec<u8>, usize) {
    let Some(lead) = lead else {
        return ([mark, body].concat(), buf.write_pos);
    };
    let (declaration, root) = body.split_at(lead);
    let end = buf.write_pos + mark.len() + lead;
    let pending = buf.render_pending.as_deref();
    let stored = (!buf.loaded && !buf.file) || pending.is_some_and(crate::stream::is_unloaded_write_mark);
    let held: &[u8] = if stored { &[] } else { &buf.bytes };
    let old = held.get(end..).unwrap_or_default();
    ([mark, declaration, old, root].concat(), end + old.len())
}

/// The bytes of the declaration `text` begins with, in `enc`, and of the line end the writer puts behind it when it indents. A
/// line feed of the document itself stands behind the position (`O0_oL_w1252`, `O0_dL_w1252`).
fn declaration_len(text: &str, enc: DeclaredEncoding, indent: bool) -> usize {
    let end = text.find("?>").map_or(0, |i| i + 2);
    // The declaration is ASCII.
    let chars = end + if indent { 2 } else { 0 };
    let width = match enc {
        DeclaredEncoding::Utf16 => 2,
        DeclaredEncoding::Utf32 => 4,
        _ => 1,
    };
    chars * width
}

/// Whether the stream stands where a document left it behind its declaration, and nothing was written since: by [`write_ruled`],
/// or by [`write_at_position`] as a document with a declaration of its own.
fn behind_a_declaration(buf: &crate::stream::BlobBuf) -> bool {
    let since = (buf.content_edits, buf.line_breaks.default_text_writes());
    let own = buf.line_breaks.xml_last.is_some_and(|l| {
        (l.edits, l.texts, l.stopped) == (since.0, since.1, false)
            && matches!(
                written_from(l.kind),
                Some(Written::DeclaredDocument | Written::Latin1Document)
            )
    });
    buf.xml_position || own
}

/// Whether main's write goes behind the bytes an XML document left in the stream: without a byte order mark
/// ([`write_ruled`]'s rule for every writer).
pub(super) fn unmarked(stream: &Value) -> Result<bool, Signal> {
    let (b, _) = crate::stream::out_buf(Some(&mut stream.clone()))?;
    let buf = b.borrow();
    Ok(buf.xml_position && buf.write_pos != 0)
}

/// Writes `text`, the serialised receiver `h`, at the stream's position as [`over_old_bytes`] says, in the encoding its
/// declaration names, a byte order mark first only at position 0 (assumed `xml-write-declared-encoding`): an XmlElement or a
/// document of [`measured_declaration`], through its own type or an XmlNode (`O0_n*`), with or without XmlWriteOptions
/// (`options`; `indent`: they leave the indentation on), into a Blob or a File. `mains`: main writes such a document too;
/// `appends`: without a mark behind other bytes. Where main leaves the same bytes and where they are pinned the write itself is
/// not flagged, only the next one (`BlobBuf::xml_position`). False, and nothing written: another receiver, a stream a write
/// stopped in or .NET wrote to, or a character without a byte.
pub(super) fn write_ruled(
    recv: Receiver,
    h: &Handle,
    stream: &mut Value,
    text: &str,
    (options, indent): (bool, bool),
    mains: bool,
    appends: bool,
) -> Result<bool, Signal> {
    let (b, stream_enc) = crate::stream::out_buf(Some(stream))?;
    let (behind, start, elsewhere) = {
        let buf = b.borrow();
        let behind = behind_a_declaration(&buf);
        // Of two OutStreams opened on the empty Blob the runner does not know whose position this is until a document was
        // written; BC gives each its own (`OpenBefore_P_w1252`), so main's answer stays.
        let shared = !behind && buf.write_pos != 0 && buf.line_breaks.empty_opens > 1;
        // After a `WriteTo` that stopped, only the writes measured behind it are served (`write_at_position`,
        // `write_after_stop`); every other keeps main's answer.
        let stopped = buf.line_breaks.after_stop.is_some() || buf.line_breaks.xml_last.is_some_and(|l| l.stopped);
        let elsewhere = shared || buf.dotnet_ahead || stopped || buf.file_streams.second;
        (behind, buf.write_pos, elsewhere)
    };
    // Unindented, `text` ends the line twice after a read declaration with an encoding, BC once (`O0_oL_w1252`, `O0_pL_utf8`).
    // The line break is pull request 12394's rule: until then main's answer stays.
    let elsewhere = elsewhere || !indent && super::declared_encoding::line_feed_after_read_declaration(h);
    let has_declaration = with(h, |d| matches!(d, XData::Document { decl: Some(_), .. }));
    let declared = match kind(h) {
        "XmlDocument" => measured_declaration(h),
        "XmlElement" => Some(Declared::NONE),
        "XmlComment" | "XmlText" | "XmlCData" | "XmlProcessingInstruction" | "XmlAttribute" => Some(Declared::NONE),
        _ => None,
    };
    let attribute = kind(h) == "XmlAttribute";
    let Some(Declared { enc, named, .. }) = declared.filter(|_| !elsewhere) else {
        return Ok(false);
    };
    let Some(body) = enc.encode(text) else {
        return Ok(false);
    };
    let mark = if start == 0 && !attribute { enc.mark() } else { &[] };
    let lead = named.then(|| declaration_len(text, enc, indent));
    let (bytes, after) = over_old_bytes(&b.borrow(), mark, &body, lead);
    // An attribute, unlike the other nodes, moves the stream behind its bytes.
    let after = if attribute { start + bytes.len() } else { after };
    let (clean, as_main) = {
        let buf = b.borrow();
        let history = &buf.line_breaks;
        let opens = (history.out_opens(), history.empty_opens, history.xml_write_tos);
        let first = (opens, buf.bytes.len(), start) == ((1, 1, 0), 0, 0);
        let contiguous = bytes.len() == mark.len() + body.len();
        let as_main = mains && !behind && !history.xml_differs_from_main && (start == 0 || appends) && contiguous;
        let pinned = first && (recv, options) == (Receiver::Own, false) && pinned_bytes(h, stream_enc, text);
        (as_main || pinned, as_main)
    };
    if !clean {
        assume(Assumption::XmlWriteDeclaredEncoding);
    }
    let measured = crate::stream_borrowed::measured_next(&b.borrow());
    let write = || {
        crate::stream::write_bytes(&b, &bytes);
        Ok(())
    };
    if start == 0 && !has_declaration && !options && kind(h) == "XmlDocument" {
        // As main's write of it (`write_to.rs` `resets_shared_position`).
        crate::stream_self_copy::carry(&b, crate::stream_self_copy::After::Start, write)?;
    } else {
        write()?;
    }
    let mut buf = b.borrow_mut();
    // Main's write goes behind its bytes; a document without a declaration of its own that resets the shared position too.
    let main_end = as_main.then_some(buf.write_pos);
    crate::stream_borrowed::keep_position(&mut buf, after, main_end);
    crate::stream_borrowed::note_measured(&mut buf, measured);
    buf.line_breaks.xml_differs_from_main = false;
    crate::stream_copy_cut::own_positions(&mut buf);
    Ok(true)
}

/// Writes `text`, the serialised receiver `h`, as the module header says, and answers where it wrote; `None` (nothing
/// written) for a receiver or stream history it does not cover ([`measured_receiver`], [`measured_history`]), which keeps
/// main's write. `latin1`: the document declares ISO-8859-1.
pub(super) fn write_at_position(
    recv: Receiver,
    h: &Handle,
    stream: &mut Value,
    text: &str,
    latin1: bool,
) -> Result<Option<Placed>, Signal> {
    let Some(w) = measured_receiver(recv, h) else {
        return Ok(None);
    };
    let (b, _) = crate::stream::out_buf(Some(stream))?;
    if !measured_history(&b.borrow(), w, recv, false) {
        return Ok(None);
    }
    let mut bytes = Vec::new();
    if latin1 {
        for c in text.chars() {
            match u8::try_from(u32::from(c)) {
                Ok(b) => bytes.push(b),
                // A character ISO-8859-1 has no byte for: not measured.
                Err(_) => return Ok(None),
            }
        }
    } else {
        bytes.extend_from_slice(text.as_bytes());
    }
    let (pos, held, main_state) = {
        let buf = b.borrow();
        (buf.write_pos, buf.bytes.len(), !buf.line_breaks.xml_differs_from_main)
    };
    let attribute = w == Written::Attribute;
    let mark: &[u8] = if pos == 0 && !attribute && !latin1 {
        UTF8_MARK
    } else {
        &[]
    };
    let enc = if latin1 {
        DeclaredEncoding::Iso8859_1
    } else {
        DeclaredEncoding::Utf8
    };
    let named = matches!(w, Written::DeclaredDocument | Written::Latin1Document);
    let lead = named.then(|| declaration_len(text, enc, true));
    let contiguous = mark.len() + bytes.len();
    let (bytes, after) = over_old_bytes(&b.borrow(), mark, &bytes, lead);
    let after = if attribute { pos + bytes.len() } else { after };
    let measured = crate::stream_borrowed::measured_next(&b.borrow());
    crate::stream::write_bytes(&b, &bytes);
    b.borrow_mut().write_pos = after;
    crate::stream_borrowed::note_measured(&mut b.borrow_mut(), measured);
    // Main leaves no old bytes inside the document.
    let main_state = main_state && bytes.len() == contiguous;
    if named {
        crate::stream_copy_cut::own_positions(&mut b.borrow_mut());
    }
    let main_pos = main_write_pos(main_state, w, recv, pos, held, bytes.len());
    // The bytes and the position main's write leaves (a text, comment, CDATA or processing instruction from 0, pinned by
    // corpus:"LT P90 CData Read"/WriteTo_OutStream_TwiceIntoSameStream).
    Ok(Some(Placed {
        written: w,
        recv,
        stopped: false,
        fresh: (held, pos) == (0, 0),
        pos: after,
        main_pos,
        main_bytes: None,
    }))
}

/// Where main's write (`write_to.rs`) leaves the position, when it writes the same bytes as [`write_at_position`] did from the
/// same state (`main_state`: the buffer is main's; `pos`, `held`: its position and length before; `len`: the bytes written):
/// only at position 0, where main writes the mark too. A text, comment, CDATA or processing instruction rewinds to 0; a
/// document or element moves past its bytes; an XmlAttribute through its own type, into an empty buffer, rewinds to 0.
/// `None` where main refuses (an XmlAttribute into a buffer that holds bytes, ISO-8859-1 and processing-instruction-first
/// documents) or writes other bytes (an XmlAttribute through an XmlNode gets a mark on main).
fn main_write_pos(main_state: bool, w: Written, recv: Receiver, pos: usize, held: usize, len: usize) -> Option<usize> {
    use Written::*;
    match (main_state, pos, w, recv, held) {
        (true, 0, Text | Comment | CData | Pi, _, _) => Some(0),
        (true, 0, Element | Document | DeclaredDocument, _, _) => Some(len),
        (true, 0, Attribute, Receiver::Own, 0) => Some(0),
        _ => None,
    }
}
