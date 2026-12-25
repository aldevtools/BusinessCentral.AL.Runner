//! Which rows a list longer than a load holds after an action, and what First, Last, Next and Previous read then
//! (`held_around_row.rs`). The three pages of the measurement: "Curr" with OnAfterGetRecord and OnAfterGetCurrRecord, "Plain" with
//! OnAfterGetRecord alone, "Find" with OnFindRecord and OnNextRecord too. Every expected text is what a real service tier logged for
//! the cell named above it (assumption `last-long-list-code`); a run of rows is written `25..45`.
use al_builtins::value::Value;

const OBJECTS: &str = r#"
table 50900 "RX Row"
{
    fields { field(1; Id; Integer) { } field(2; Name; Text[30]) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
codeunit 50901 "RX Log"
{
    SingleInstance = true;
    var T: Text;
    procedure Add(S: Text) begin T += S + ' '; end;
    procedure Take() R: Text begin R := T; T := ''; end;
}
"#;

const PAGE: &str = r#"
page @ID "RX @KIND"
{
    PageType = List;
    SourceTable = "RX Row";
    InsertAllowed = false;
    DeleteAllowed = false;
    layout { area(Content) { repeater(Rows) { field(NoF; Rec.Name) { Editable = false; } } } }
    actions { area(Processing) {
        action(Go) { trigger OnAction() begin if Target.Get() > 0 then Rec.Get(Target.Get()); Log.Add('A'); end; }
    } }
    trigger OnAfterGetRecord() begin Log.Add(Format(Rec.Id)); end;
    @TRIGGERS
    var Log: Codeunit "RX Log"; Target: Codeunit "RX Target";
}
codeunit 1@ID "RX @KIND Test"
{
    var Log: Codeunit "RX Log"; Target: Codeunit "RX Target";
    // Steps: Nn Next n times, Gn GoToKey, L Last, An the action puts row n into Rec, P the action leaves Rec; then what is logged:
    // l Last, f First, n Next, Previous twice, Last and First, X and Y Next and Previous 25 times.
    procedure Run(Rows: Integer; Steps: Text) T: Text
    var P: TestPage "RX @KIND"; R: Record "RX Row"; I: Integer; S: Text; N: Integer;
    begin
        for I := 1 to Rows do begin R.Id := I; R.Name := 'R' + Format(I); R.Insert(); end;
        P.OpenEdit(); P.First();
        foreach S in Steps.Split(' ') do begin
            if StrLen(S) > 1 then Evaluate(N, S.Substring(2));
            case S[1] of
                'N': for I := 1 to N do P.Next();
                'G': P.GoToKey(N);
                'L': P.Last();
                'A', 'P':
                    begin
                        if S[1] = 'P' then N := 0;
                        Target.Set(N); Log.Take(); P.Go.Invoke();
                        T := 'a[' + Log.Take() + ']' + P.NoF.Value();
                    end;
                'l': T += ' l=' + Format(P.Last()) + Seen(P);
                'f': T += ' f=' + Format(P.First()) + Seen(P);
                'n':
                    begin
                        T += ' n=' + Format(P.Next()) + Seen(P);
                        T += ' p=' + Format(P.Previous()) + Seen(P);
                        T += ' p=' + Format(P.Previous()) + Seen(P);
                        T += ' l=' + Format(P.Last()) + Seen(P);
                        T += ' f=' + Format(P.First()) + Seen(P);
                    end;
                'X': for I := 1 to 25 do if P.Next() then T += ' n' + Seen(P) else T += ' n-';
                'Y': for I := 1 to 25 do if P.Previous() then T += ' p' + Seen(P) else T += ' p-';
            end;
        end;
        P.Close();
    end;
    local procedure Seen(var P: TestPage "RX @KIND"): Text
    begin
        exit('[' + Log.Take() + ']' + P.NoF.Value());
    end;
}
"#;

const TARGET: &str = r#"
codeunit 50902 "RX Target"
{
    SingleInstance = true;
    var Id: Integer;
    procedure Set(New: Integer) begin Id := New; end;
    procedure Get(): Integer begin exit(Id); end;
}
"#;

/// The log from the action on: the reads before `A` are not this file's subject.
fn after_action(kind: &str, rows: i32, steps: &str) -> String {
    let (id, triggers) = match kind {
        "Curr" => (
            50910,
            "trigger OnAfterGetCurrRecord() begin Log.Add('C' + Format(Rec.Id)); end;",
        ),
        "Plain" => (50911, ""),
        _ => (
            50912,
            "trigger OnFindRecord(Which: Text): Boolean begin exit(Rec.Find(Which)); end;
             trigger OnNextRecord(Steps: Integer): Integer begin exit(Rec.Next(Steps)); end;",
        ),
    };
    let page = PAGE
        .replace("@ID", &id.to_string())
        .replace("@KIND", kind)
        .replace("@TRIGGERS", triggers);
    let src = format!("{OBJECTS}{TARGET}{page}");
    let args = vec![Value::Integer(rows), Value::Text(steps.into())];
    let log = al_testkit::text(al_testkit::run_with(&src, &format!("RX {kind} Test"), "Run", args).map(|(v, _)| v));
    let (_, rest) = log.split_once('A').expect("the action ran");
    format!("a[A{}", runs_of_rows(rest))
}

/// `21 22 23 24` as `21..24`, two rows in a row as they are.
fn runs_of_rows(log: &str) -> String {
    let mut out: Vec<String> = Vec::new();
    let mut run: Vec<i32> = Vec::new();
    let mut flush = |run: &mut Vec<i32>, out: &mut Vec<String>| {
        match run.as_slice() {
            [] => {}
            [a] => out.push(a.to_string()),
            [a, b] => out.push(format!("{a} {b}")),
            [a, .., b] => out.push(format!("{a}..{b}")),
        }
        run.clear();
    };
    let spaced = log.replace('[', "[ ").replace(']', " ]");
    for word in spaced.split_whitespace() {
        match word.parse::<i32>() {
            Ok(v) => {
                let goes_on = match run.as_slice() {
                    [] => true,
                    [a] => (v - a).abs() == 1,
                    [.., a, b] => v - b == b - a,
                };
                if !goes_on {
                    flush(&mut run, &mut out);
                }
                run.push(v);
            }
            Err(_) => {
                flush(&mut run, &mut out);
                out.push(word.to_string());
            }
        }
    }
    flush(&mut run, &mut out);
    let text = out.join(" ").replace("[ ", "[").replace(" ]", "]");
    match text.starts_with(']') {
        true => text,
        false => format!(" {text}"),
    }
}

/// After Last or a GoToKey past the first load an action reads one load back, not up to the first row; First then reads the rest.
#[test]
fn one_load_goes_back_and_first_reads_on_to_the_top() {
    // Curr_45_L_Ping_f
    assert_eq!(
        after_action("Curr", 45, "L P f"),
        "a[A 45 45..25 45 45 C45]R45 f=Yes[25..1 1 C1]R1"
    );
    // Plain_45_L_Ping_f
    assert_eq!(
        after_action("Plain", 45, "L P f"),
        "a[A 45 45..25]R45 f=Yes[45 25..1]R1"
    );
    // Find_45_L_Ping_f
    assert_eq!(after_action("Find", 45, "L P f"), "a[A 45 45..25]R45 f=Yes[45 25..1]R1");
}

/// The end of the view is not among the rows held: Last reads on to it, Next onto the last row held reads the next load.
#[test]
fn last_and_next_read_on_from_the_last_row_held() {
    // Curr_45_N3_Get24_l
    assert_eq!(
        after_action("Curr", 45, "N2 A24 l"),
        "a[A 24 24..43 24 24 C24 24..43 24..4 24 24 C24]R24 l=Yes[43..45 45 C45]R45"
    );
    // Plain_45_N25_Get24_l
    assert_eq!(
        after_action("Plain", 45, "N24 A24 l"),
        "a[A 24 24..43 24..4]R24 l=Yes[24 43..45]R45"
    );
    // Curr_45_N3_Get24_X
    assert_eq!(
        after_action("Curr", 45, "N2 A24 X"),
        "a[A 24 24..43 24 24 C24 24..43 24..4 24 24 C24]R24 n[25 25 C25]R25 n[26 26 C26]R26 n[27 27 C27]R27 n[28 28 C28]R28 n[29 29 C29]R29 n[30 30 C30]R30 n[31 31 C31]R31 n[32 32 C32]R32 n[33 33 C33]R33 n[34 34 C34]R34 n[35 35 C35]R35 n[36 36 C36]R36 n[37 37 C37]R37 n[38 38 C38]R38 n[39 39 C39]R39 n[40 40 C40]R40 n[41 41 C41]R41 n[42 42 C42]R42 n[43..45 43 43 C43]R43 n[44 44 C44]R44 n[45 45 C45]R45 n- n- n- n-"
    );
    // Plain_45_N3_Get24_X
    assert_eq!(
        after_action("Plain", 45, "N2 A24 X"),
        "a[A 24 24..43 24 24..43 24..4]R24 n[]R25 n[]R26 n[]R27 n[]R28 n[]R29 n[]R30 n[]R31 n[]R32 n[]R33 n[]R34 n[]R35 n[]R36 n[]R37 n[]R38 n[]R39 n[]R40 n[]R41 n[]R42 n[42..45]R43 n[]R44 n[]R45 n- n- n- n-"
    );
    // Find_45_N3_Get24_X
    assert_eq!(
        after_action("Find", 45, "N2 A24 X"),
        "a[A 24 24..43 24 24..43 24..4]R24 n[]R25 n[]R26 n[]R27 n[]R28 n[]R29 n[]R30 n[]R31 n[]R32 n[]R33 n[]R34 n[]R35 n[]R36 n[]R37 n[]R38 n[]R39 n[]R40 n[]R41 n[]R42 n[42..45]R43 n[]R44 n[]R45 n- n- n- n-"
    );
}

/// Previous on the first row held reads up to a load before it. Fewer rows than a load: it answers No and the next one moves.
#[test]
fn previous_on_the_first_row_held_reads_a_load_up() {
    // Curr_30_G25_Ping_Y
    assert_eq!(
        after_action("Curr", 30, "G25 P Y"),
        "a[A 25 25..30 25..5 25 25 C25]R25 p[24 24 C24]R24 p[23 23 C23]R23 p[22 22 C22]R22 p[21 21 C21]R21 p[20 20 C20]R20 p[19 19 C19]R19 p[18 18 C18]R18 p[17 17 C17]R17 p[16 16 C16]R16 p[15 15 C15]R15 p[14 14 C14]R14 p[13 13 C13]R13 p[12 12 C12]R12 p[11 11 C11]R11 p[10 10 C10]R10 p[9 9 C9]R9 p[8 8 C8]R8 p[7 7 C7]R7 p[6 6 C6]R6 p[5 5 C5]R5 p- p[4..1 4 4 C4]R4 p[3 3 C3]R3 p[2 2 C2]R2 p[1 1 C1]R1"
    );
    // Plain_45_N3_Get24_Y
    assert_eq!(
        after_action("Plain", 45, "N2 A24 Y"),
        "a[A 24 24..43 24 24..43 24..4]R24 p[]R23 p[]R22 p[]R21 p[]R20 p[]R19 p[]R18 p[]R17 p[]R16 p[]R15 p[]R14 p[]R13 p[]R12 p[]R11 p[]R10 p[]R9 p[]R8 p[]R7 p[]R6 p[]R5 p[]R4 p- p[3..1]R3 p[]R2 p[]R1 p-"
    );
    // Find_45_N3_Get24_Y
    assert_eq!(
        after_action("Find", 45, "N2 A24 Y"),
        "a[A 24 24..43 24 24..43 24..4]R24 p[]R23 p[]R22 p[]R21 p[]R20 p[]R19 p[]R18 p[]R17 p[]R16 p[]R15 p[]R14 p[]R13 p[]R12 p[]R11 p[]R10 p[]R9 p[]R8 p[]R7 p[]R6 p[]R5 p[]R4 p- p[3..1]R3 p[]R2 p[]R1 p-"
    );
}

/// The action left a row outside the rows held: the list is read from that row, then around it.
#[test]
fn a_row_the_client_did_not_hold_reads_the_list_from_it_first() {
    // Curr_45_N3_Get28_n
    assert_eq!(
        after_action("Curr", 45, "N2 A28 n"),
        "a[A 28 28..45 28 28 C28 28..45 28..8 28 28 C28]R28 n=Yes[29 29 C29]R29 p=Yes[28 28 C28]R28 p=Yes[27 27 C27]R27 l=Yes[45 45 C45]R45 f=Yes[8..1 1 C1]R1"
    );
    // Plain_45_N3_Get28_n
    assert_eq!(
        after_action("Plain", 45, "N2 A28 n"),
        "a[A 28 28..45 28 28..45 28..8]R28 n=Yes[]R29 p=Yes[]R28 p=Yes[]R27 l=Yes[]R45 f=Yes[45 8..1]R1"
    );
    // Find_45_N3_Get28_n
    assert_eq!(
        after_action("Find", 45, "N2 A28 n"),
        "a[A 28 28..45 28 28..45 28..8]R28 n=Yes[]R29 p=Yes[]R28 p=Yes[]R27 l=Yes[]R45 f=Yes[45 8..1]R1"
    );
}

/// A list with OnFindRecord and OnNextRecord whose load ended exactly on the first or last row does not know that end.
#[test]
fn a_find_list_knows_an_end_only_from_a_short_load() {
    // Find_45_N21_Get21_n
    assert_eq!(
        after_action("Find", 45, "N20 A21 n"),
        "a[A 21 21..40 21..1]R21 n=Yes[]R22 p=Yes[]R21 p=Yes[]R20 l=Yes[20 40..45]R45 f=Yes[1]R1"
    );
    // Plain_45_N21_Get21_n
    assert_eq!(
        after_action("Plain", 45, "N20 A21 n"),
        "a[A 21 21..40 21..1]R21 n=Yes[]R22 p=Yes[]R21 p=Yes[]R20 l=Yes[20 40..45]R45 f=Yes[]R1"
    );
}

/// Next onto row 20 of a list with OnFindRecord and OnNextRecord reads the next load: row 21 is held when an action leaves it.
#[test]
fn next_onto_the_last_row_of_the_first_load_reads_on_in_a_find_list() {
    // Find_30_N20_Get21_n
    assert_eq!(
        after_action("Find", 30, "N19 A21 n"),
        "a[A 21 21..30 21..1]R21 n=Yes[]R22 p=Yes[]R21 p=Yes[]R20 l=Yes[]R30 f=Yes[30 1]R1"
    );
    // Find_45_N29_Ping_l
    assert_eq!(
        after_action("Find", 45, "N28 P l"),
        "a[A 29 29..45 29..9]R29 l=Yes[]R45"
    );
}
