//! The AL call stack of an error (`GetLastErrorCallStack`).
//!
//! The VM keeps the routine and the current statement position of every frame on the stack
//! (`Session::call_stack`, set by `Stmt::Pos` markers). An error is not given its stack when it
//! is raised: each frame it unwinds through adds its own line, innermost first, and the frame
//! that catches it (`asserterror`, a TryFunction call, a guarded `Codeunit.Run`) adds the last.
//!
//! The corpus pins the text (corpus:"Test Codeunit Al Call Stack", and on BC 27.5
//! corpus:"Probe Session Callstack" for codeunit, table, field-trigger and event
//! frames and for the line counting):
//!
//! ```text
//! "Object Name"(CodeUnit 60212).RaiseError line 2 - App Name by Publisher version 1.0.0.0
//! ```
//!
//! One frame per line, innermost first (`SessionInformation.Callstack` and `GetLastErrorCallStack`
//! show a backslash after each frame instead of the line feed kept here, `ErrorInfo.Callstack` of a collected error a CR LF; corpus
//! session-system/TestSessionInformationCallstackContracts.al:12-14); a trigger is `OnRun(Trigger)`; `line` is the line of the
//! statement that was running minus the line of the `procedure` or `trigger` keyword. A frame the
//! format is not known for (an object type that has not been measured, a routine
//! with no source) puts `UNTRACKED_CALL_STACK` in the stack, and no text function reads a text
//! that holds it.
//!
//! The AL call stack of an error (`GetLastErrorCallStack`) and the live stack
//! (`SessionInformation.Callstack`). Entry points: `add_frame`, `add_leaving_frame` (an error leaving
//! a routine, by `Session::call_inner`), `add_top_frame`, `live_call_stack`, `set_runner_frames`,
//! `frame_line`.

use crate::{CallFrame, Session};
use al_builtins::native::{AlError, ErrorFrame, UNTRACKED_CALL_STACK};
use al_ir as ir;

impl Session {
    /// Adds the frame at the top of the call stack to the error's stack, then the frames below it. Called where an error is caught
    /// (`asserterror`, a TryFunction call, a guarded `Codeunit.Run`): BC keeps the whole stack of the raise, so the text of
    /// `GetLastErrorCallStack` after it also holds the frames of the catcher's callers, down to the test procedure
    /// (corpus:"LT AG Callstack Full Text", `lasttry` and `lastassert` of every context: own=3 in a test
    /// procedure, 4 in a Codeunit.Run, 6 in an event subscriber, 4 in a page trigger). No frame, no change.
    pub(crate) fn add_top_frame(&self, e: &mut AlError) {
        for (&object, &frame) in self.frames.iter().zip(&self.call_stack).rev() {
            self.add_frame(e, object, frame);
        }
    }

    /// Moves the current statement position of the top frame to `p` for the error being raised, without a coverage hit (the
    /// header of a DotNet `foreach`: `Compiler::foreach`).
    pub(crate) fn at_line_of(&mut self, p: u32) {
        if let Some(top) = self.call_stack.last_mut() {
            top.pos = p;
        }
    }

    /// Sets the frames of the test runner that stand below a test's frames (the corpus job and
    /// `al-runner` set them; a session without a runner has none).
    pub fn set_runner_frames(&mut self, frames: String) {
        self.runner_frames = frames;
    }

    /// `SessionInformation.Callstack`: the live frames, innermost first, a backslash after each,
    /// then the runner's. `None` where a frame has no pinned format (the caller refuses).
    pub(crate) fn live_call_stack(&self) -> Option<String> {
        if self.events.unpinned_event_depth > 0 {
            return None;
        }
        let mut out = String::new();
        for (&object, &frame) in self.frames.iter().zip(&self.call_stack).rev() {
            out.push_str(&frame_line(&self.engine.program, object, frame)?);
            out.push('\\');
        }
        out.push_str(&self.runner_text_frames());
        Some(out)
    }

    /// The frames of the test runner below the test in a call stack text, with a backslash after each. The run sets them
    /// per test codeunit by its routing (`al-testrun` `runner_frames`): six where Microsoft's runner 130450 runs the codeunit, none
    /// on BC 28 and later for a codeunit on the TestRunnerHub leg (session-system/callstack/CallstackRunnerFrames.al,
    /// corpus:"LT AG Cs Holder"/Shape).
    pub(crate) fn runner_text_frames(&self) -> String {
        self.runner_frames.clone()
    }

    /// `ErrorInfo.Callstack` of an error collected now: the live frames, innermost first, a CR LF after each, then the runner's
    /// frames, CR LF after each (corpus:page:"LT AG Cs Card", corpus:"LT AG Callstack Full Text"/CallstackFullText_ReadInTestProcedure, corpus:"LT AG Callstack Full Text"/CallstackFullText_ReadInCodeunitRun, corpus:"LT AG Callstack Full Text"/CallstackFullText_ReadInEventSubscriber: the
    /// text ends with the last frame of the test app and CR LF, and the runner's frames follow, see `runner_text_frames`).
    /// A frame whose format is not pinned stands as `UNTRACKED_CALL_STACK`, so no text function reads past it; inside an
    /// event of an unpinned kind the text is the mark alone.
    pub(crate) fn collected_call_stack(&self) -> String {
        if self.events.unpinned_event_depth > 0 {
            return UNTRACKED_CALL_STACK.to_string();
        }
        let mut out = String::new();
        for (&object, &frame) in self.frames.iter().zip(&self.call_stack).rev() {
            match frame_line(&self.engine.program, object, frame) {
                Some(line) => out.push_str(&line),
                None => {
                    out.push_str(UNTRACKED_CALL_STACK);
                    return out;
                }
            }
            out.push_str("\r\n");
        }
        out.push_str(&self.runner_text_frames().replace('\\', "\r\n"));
        out
    }

    /// Adds the line of routine `frame` of `object` to the error's stack, and its place to the error's frames
    /// (`AlError::frames`, one per line, for tools: issue 9985).
    pub(crate) fn add_frame(&self, e: &mut AlError, object: usize, frame: CallFrame) {
        if !e.call_stack.is_empty() {
            e.call_stack.push('\n');
        }
        match frame_line(&self.engine.program, object, frame) {
            Some(line) => e.call_stack.push_str(&line),
            None => e.call_stack.push_str(UNTRACKED_CALL_STACK),
        }
        e.push_frame(ErrorFrame {
            object: object as u32,
            routine: frame.routine as u32,
            pos: statement_pos(&self.engine.program, object, frame),
        });
    }

    /// An error leaves routine `frame` of `object`: it takes the routine's frame, and a failing page background task's error
    /// is the test session's last error from here on (`pages/background.rs` `bg_error_left_routine`).
    pub(crate) fn add_leaving_frame(&mut self, e: &mut AlError, object: usize, frame: CallFrame) {
        self.add_frame(e, object, frame);
        let routine = self.engine.program.objects[object].routines.get(frame.routine);
        if routine.is_some_and(crate::ui::is_handler_routine) {
            e.raised_by.handler = true;
            e.raised_by.message_or_confirm = false;
        }
        self.bg_error_left_routine();
    }
}

/// What a line of an error's stack for routine `routine` of `object` begins with: its frame up to the line number
/// (`frame_line`). `None` where the format is not known.
pub(crate) fn frame_head(program: &ir::Program, object: usize, routine: usize) -> Option<String> {
    let pos = program.objects[object].routines.get(routine)?.pos;
    let line = frame_line(
        program,
        object,
        CallFrame {
            event: false,
            subscriber: false,
            routine,
            pos,
            instance: std::ptr::null(),
            serial: 0,
        },
    )?;
    line.find(" line ").map(|i| line[..i].to_string())
}

/// The position id a frame stands at: the statement that was running. The event frame of a publisher stands at its
/// `end` (corpus:"Probe Session Callstack"/CharAt: an empty publisher is line 2).
fn statement_pos(program: &ir::Program, object: usize, frame: CallFrame) -> u32 {
    match program.objects[object].routines.get(frame.routine) {
        Some(routine) if frame.event => routine.end_pos,
        _ => frame.pos,
    }
}

/// The text of one frame; `None` where the format is not known.
///
/// Measured (corpus:"Probe Callstack Sources"/Callstack_FromTablePageReportAndExtensionCode,
/// BC 27.5): the object type is `CodeUnit`, `Table`, `Page`, `PageExtension`, `Report` or `ReportExtension`; a
/// trigger of an action or of a report data item is named `"<action or item> - <trigger>"` with `(Trigger)`
/// after it; a procedure with a name that is not a plain identifier is quoted
/// (corpus:"PW Refused Builtins Probe"/Callstack_QuotedProcedureName). A trigger inside any other control, query,
/// xmlport and the other object types have not been measured.
fn frame_line(program: &ir::Program, object: usize, frame: CallFrame) -> Option<String> {
    let obj = &program.objects[object];
    let routine = obj.routines.get(frame.routine)?;
    use ir::ObjKind;
    let kind = match obj.kind {
        _ if obj.uncompiled => return None,
        ObjKind::Codeunit => "CodeUnit",
        ObjKind::Table => "Table",
        ObjKind::Page => "Page",
        ObjKind::PageExtension => "PageExtension",
        ObjKind::Report => "Report",
        ObjKind::ReportExtension => "ReportExtension",
        // corpus:"LT P128 CS Tests"/P128_Callstack_QueryAndXmlportProcedures (procedures), corpus:"LT P129 CS Query Test"/P129_Callstack_QueryOnBeforeOpen
        // (OnBeforeOpen), corpus:"LT P129 CS XmlPort"/P129_Callstack_XmlPortTriggersAndProcedures and corpus:"LT P135 CS Tests Xml"/P135_Callstack_XmlportElements.
        // corpus:"LT P129 CS Table Ext": the extension's own OnInsert, OnModify, OnDelete and OnRename,
        // an OnValidate of its field and a procedure.
        ObjKind::TableExtension => "TableExtension",
        ObjKind::Query => "Query",
        ObjKind::XmlPort => "XmlPort",
        _ => return None,
    };
    // The triggers of a query or an xmlport the corpus measured; any other is not pinned.
    let pinned_trigger = match obj.kind {
        ObjKind::Query => matches!(
            (routine.container.as_ref().map(|c| c.0.as_str()), routine.name.as_str()),
            (None, "OnBeforeOpen")
        ),
        ObjKind::XmlPort => matches!(
            (routine.container.as_ref().map(|c| c.0.as_str()), routine.name.as_str()),
            (None, "OnPreXmlPort" | "OnPostXmlPort")
                | (Some("tableelement"), "OnPreXmlItem" | "OnAfterGetRecord")
                | (Some("fieldelement"), "OnBeforePassField")
                | (Some("textelement"), "OnBeforePassVariable")
        ),
        ObjKind::TableExtension => match (routine.field, routine.name.as_str()) {
            (Some(_), name) => name == "OnValidate",
            (None, name) => matches!(name, "OnInsert" | "OnModify" | "OnDelete" | "OnRename"),
        },
        _ => true,
    };
    if routine.is_trigger && !pinned_trigger {
        return None;
    }
    // A name with a character other than a letter, digit, underscore, blank or parenthesis is not measured.
    if !routine
        .name
        .chars()
        .all(|c| c.is_ascii_alphanumeric() || matches!(c, '_' | ' ' | '(' | ')'))
    {
        return None;
    }
    let stmt = program.pos(statement_pos(program, object, frame))?;
    let signature = program.pos(routine.pos)?;
    let line = stmt.line.checked_sub(signature.line)?;
    let name = match (routine.field, &routine.container) {
        // "<field> - OnValidate" is one quoted name (same file:186).
        (Some(f), _) => {
            // A table extension's field trigger: the field of the extended table.
            let table = match obj.kind {
                ObjKind::TableExtension => program
                    .objects
                    .heads()
                    .iter()
                    .find(|o| o.kind == ObjKind::Table && o.id.is_some() && o.id == obj.extends_id)?
                    .table
                    .as_ref()?,
                _ => obj.table.as_ref()?,
            };
            let field = table.fields.get(f)?;
            format!("\"{} - {}\"", field.name, routine.name)
        }
        (None, Some((section, owner))) if routine.is_trigger => {
            // A page field's OnValidate, OnLookup, OnDrillDown and OnAssistEdit (corpus:"LT P128 CS Tests"/P128_Callstack_PageControlTriggers,
            // corpus:"LT P129 CS Page Controls"/P129_Callstack_PageFieldTriggers) and the xmlport element triggers checked above.
            let page_field = section == "field"
                && matches!(obj.kind, ObjKind::Page)
                && matches!(
                    routine.name.as_str(),
                    "OnValidate" | "OnLookup" | "OnDrillDown" | "OnAssistEdit"
                );
            let xml_element = matches!(obj.kind, ObjKind::XmlPort)
                && matches!(section.as_str(), "tableelement" | "fieldelement" | "textelement");
            if (matches!(section.as_str(), "action" | "dataitem") || page_field || xml_element)
                && !owner.is_empty()
                && !owner.contains('"')
            {
                format!("\"{owner} - {}\"", routine.name)
            } else {
                return None;
            }
        }
        (None, _) if routine.name.chars().all(|c| c.is_ascii_alphanumeric() || c == '_') => routine.name.clone(),
        (None, _) => format!("\"{}\"", routine.name),
    };
    let mut out = format!(
        "\"{}\"({kind} {}).{name}{} line {line}",
        obj.name.replace('"', "\"\""),
        obj.id?,
        if frame.event {
            "(Event)"
        } else if routine.is_trigger {
            "(Trigger)"
        } else {
            ""
        },
    );
    if let Some(app) = program.apps.get(obj.app as usize) {
        if !app.publisher.is_empty() && !app.version.is_empty() {
            out.push_str(&format!(" - {} by {} version {}", app.name, app.publisher, app.version));
        }
    }
    Some(out)
}
