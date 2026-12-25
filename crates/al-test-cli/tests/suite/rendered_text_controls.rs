//! A page control that shows rendered content (al-vm `pages/rendered_field.rs`), read by `TestField.Value()`: one control per
//! property, plain and MultiLine, on a page a test opens and on a page a handler gets. The probe of assumption
//! `report-html-rendered-text` measured the cells. The body stays unknown, so a test sees only that the text is not empty; the
//! corpus case says that it is the same text.

use al_testrun::Outcome;

/// Controls that show the body itself: the name of the BC 28.5 cell and the properties. The cells are `P<name>` and
/// `M<name>` (plain and MultiLine), read as `same` by a standalone probe app (assumption `report-html-rendered-text`).
const SAME: &[(&str, &str)] = &[
    ("Lone", ""),
    (
        "EditExprYes",
        "Editable = not Flag; trigger OnValidate() begin Hits += 1; end;",
    ),
    ("EditExprNo", "Editable = Flag;"),
    ("EnabledFalse", "Enabled = false;"),
    ("VisTrue", "Visible = true;"),
    ("VisExprYes", "Visible = not Flag;"),
    ("VisExprNo", "Visible = Flag;"),
    ("ImpPromoted", "Importance = Promoted; ShowCaption = false;"),
    (
        "Mandatory",
        "ShowMandatory = true; NotBlank = true; QuickEntry = false;",
    ),
    (
        "AboutT",
        "AboutTitle = 'a'; AboutText = 'b'; InstructionalText = 'x'; Description = 'x'; ToolTip = 'x';",
    ),
    ("Span", "ColumnSpan = 2; RowSpan = 2; CaptionClass = 'x';"),
    ("AssistNo", "AssistEdit = false; DrillDown = false; Lookup = false;"),
    ("HideNo", "HideValue = false;"),
    ("HideExprNo", "HideValue = Flag;"),
    ("ExtNone", "ExtendedDatatype = None;"),
    ("ExtUrl", "ExtendedDatatype = Url;"),
    ("ExtMail", "ExtendedDatatype = EMail;"),
];

/// Controls that show another text, and that text: BC 28.5 cells `P<name>` and `M<name>`.
const OTHER: &[(&str, &str, &str)] = &[
    ("HideYes", "HideValue = true;", ""),
    ("HideExprYes", "HideValue = not Flag;", ""),
    (
        "ExtMasked",
        "ExtendedDatatype = Masked;",
        "\u{2022}\u{2022}\u{2022}\u{2022}\u{2022}\u{2022}\u{2022}\u{2022}\u{2022}\u{2022}",
    ),
];

/// Controls with rendered content that refuse: no accepted cell. `Width`, `Style` and `StyleExpr` are the nearest neighbors.
const NOT_MEASURED: &[(&str, &str)] = &[
    ("Width", "Width = 10;"),
    ("Style", "Style = Attention;"),
    ("StyleExpr", "StyleExpr = true;"),
    ("ExtPhone", "ExtendedDatatype = PhoneNo;"),
    ("ExtRatio", "ExtendedDatatype = Ratio;"),
    ("ValuesAllowed", "ValuesAllowed = 'A', 'B';"),
    ("TableRel", "TableRelation = \"RTC Row\";"),
];

/// `Format` of a rendered body with a length or a format number that no cell has.
const FORMAT_NOT_MEASURED: &[(&str, &str)] = &[("Length", "10, 0"), ("LengthOne", "1, 0"), ("Number3", "0, 3")];

const FLAVORS: [(&str, &str); 2] = [("P", ""), ("M", "MultiLine = true; ")];

fn source() -> String {
    let mut fields = String::new();
    let mut facts = String::new();
    let mut refused = String::new();
    let other = OTHER.iter().map(|&(name, props, shown)| (name, props, Some(shown)));
    let unmeasured = NOT_MEASURED.iter().map(|&(name, props)| (name, props, None));
    for (flavor, multiline) in FLAVORS {
        for (name, props) in SAME {
            fields += &format!("field({flavor}{name}; BodyTxt) {{ ApplicationArea = All; {multiline}{props} }}\n");
            facts += &format!("if P.{flavor}{name}.Value() = '' then Error('{flavor}{name} is empty');\n");
        }
        for (name, props, shown) in other.clone().chain(unmeasured.clone()) {
            fields += &format!("field({flavor}{name}; BodyTxt) {{ ApplicationArea = All; {multiline}{props} }}\n");
            if let Some(shown) = shown {
                facts += &format!(
                    "Shown := P.{flavor}{name}.Value(); if Shown <> '{shown}' then Error('{flavor}{name}: %1', Shown);\n"
                );
            } else {
                refused += &format!(
                    "[Test] procedure Refused_{flavor}{name}() var P: TestPage \"RTC Card\"; Shown: Text; begin Render(); P.OpenEdit(); Shown := P.{flavor}{name}.Value(); end;\n"
                );
            }
        }
    }
    // BC 28.5 cells `variant f00`/`f01`/`f02`/`f09`/`f1` and `direct` of the probe's `FormatBody`: all `Yes`,
    // the same text as the body. Two renders do not compare here, so the test sees only that the text is not empty.
    for number in [0, 1, 2, 9] {
        facts += &format!("if Format(Body(), 0, {number}) = '' then Error('text {number}');\n");
        facts += &format!("V := Body(); if Format(V, 0, {number}) = '' then Error('variant {number}');\n");
    }
    for (name, args) in FORMAT_NOT_MEASURED {
        refused += &format!(
            "[Test] procedure Refused_Format{name}() var Shown: Text; begin Render(); Shown := Format(Body(), {args}); end;\n\
             [Test] procedure Refused_FormatVariant{name}() var V: Variant; Shown: Text; begin Render(); V := Body(); Shown := Format(V, {args}); end;\n"
        );
    }
    SRC.replace("//FIELDS", &fields)
        .replace("//FACTS", &facts)
        .replace("//REFUSED", &refused)
}

const SRC: &str = r#"
table 50970 "RTC Row"
{
    fields { field(1; Id; Integer) { } field(2; Data; Blob) { } }
    keys { key(PK; Id) { } }
}
report 50971 "RTC Word"
{
    UsageCategory = None; DefaultRenderingLayout = WordOne;
    dataset { dataitem(T; "RTC Row") { column(Id; Id) { } } }
    rendering { layout(WordOne) { Type = Word; LayoutFile = 'RtcWord.docx'; } }
}
codeunit 50972 "RTC Keep"
{
    SingleInstance = true;
    var Kept: Text;
    procedure Put(T: Text) begin Kept := T; end;
    procedure Get(): Text begin exit(Kept); end;
}
page 50973 "RTC Card"
{
    PageType = Card;
    layout { area(Content) { group(G) {
//FIELDS
        // BC 28.5 cells `PShort`, `MShort`, `PLong`, `MLong` of the masked-length probe: ten bullets each.
        field(PMaskedShort; BodyTxt) { ApplicationArea = All; ExtendedDatatype = Masked; }
        field(MMaskedShort; BodyTxt) { ApplicationArea = All; MultiLine = true; ExtendedDatatype = Masked; }
        field(PMaskedLong; LongTxt) { ApplicationArea = All; ExtendedDatatype = Masked; }
        field(MMaskedLong; LongTxt) { ApplicationArea = All; MultiLine = true; ExtendedDatatype = Masked; }
        field(HiddenControl; BodyTxt) { ApplicationArea = All; Visible = false; }
    }
    group(Hidden) { Visible = false; field(InHiddenGroup; BodyTxt) { ApplicationArea = All; } }
    } }
    trigger OnOpenPage()
    var K: Codeunit "RTC Keep"; i: Integer;
    begin
        BodyTxt := K.Get();
        for i := 1 to 10 do LongTxt += K.Get();
    end;
    var BodyTxt: Text; LongTxt: Text; Flag: Boolean; Hits: Integer;
}
codeunit 50974 "RTC Tests"
{
    Subtype = Test;

    local procedure Render()
    var R: Record "RTC Row"; Tmp: Record "RTC Row" temporary; K: Codeunit "RTC Keep"; Out: OutStream; I: InStream; T: Text;
    begin
        R.DeleteAll(); R.Id := 1; R.Insert();
        Tmp.Data.CreateOutStream(Out);
        Report.SaveAs(Report::"RTC Word", '', ReportFormat::Html, Out);
        Tmp.Insert();
        Tmp.Data.CreateInStream(I);
        I.Read(T);
        K.Put(T);
    end;
    local procedure Body(): Text var K: Codeunit "RTC Keep"; begin exit(K.Get()); end;
    local procedure Facts(var P: TestPage "RTC Card") var Shown: Text; V: Variant; Bullets: Text;
    begin
//FACTS
        Bullets := '••••••••••';
        if (P.PMaskedShort.Value() <> Bullets) or (P.MMaskedShort.Value() <> Bullets) then Error('masked short');
        if (P.PMaskedLong.Value() <> Bullets) or (P.MMaskedLong.Value() <> Bullets) then Error('masked long');
    end;
    [Test] procedure OpenEdit() var P: TestPage "RTC Card"; begin Render(); P.OpenEdit(); Facts(P); P.Close(); end;
    [Test] procedure OpenView() var P: TestPage "RTC Card"; begin Render(); P.OpenView(); Facts(P); P.Close(); end;
    [Test] [HandlerFunctions('ModalCard')] procedure Modal() var P: Page "RTC Card"; begin Render(); P.RunModal(); end;
    [Test] [HandlerFunctions('RunCard')] procedure Run() var P: Page "RTC Card"; begin Render(); P.Run(); end;
    [ModalPageHandler] procedure ModalCard(var P: TestPage "RTC Card") begin Facts(P); P.OK().Invoke(); end;
    [PageHandler] procedure RunCard(var P: TestPage "RTC Card") begin Facts(P); P.Close(); end;
    [Test] procedure Refused_AssertEquals() var P: TestPage "RTC Card"; begin Render(); P.OpenEdit(); P.PLone.AssertEquals('x'); end;
//REFUSED
    [Test] procedure HiddenByLiteral() var P: TestPage "RTC Card"; Shown: Text;
    begin
        Render();
        P.OpenEdit();
        asserterror Shown := P.HiddenControl.Value();
        if GetLastErrorCode() <> 'TestFieldNotFound' then Error('control: %1', GetLastErrorCode());
        asserterror Shown := P.InHiddenGroup.Value();
        if GetLastErrorCode() <> 'TestFieldNotFound' then Error('group: %1', GetLastErrorCode());
    end;
}
"#;

#[test]
fn rendered_text_controls_show_what_the_probe_measured() {
    let all = al_testkit::outcomes_in(&source(), "RTC Tests");
    let refused = FLAVORS.len() * NOT_MEASURED.len() + 2 * FORMAT_NOT_MEASURED.len() + 1;
    assert_eq!(all.len(), 5 + refused, "{all:?}");
    let wrong: Vec<_> = all
        .iter()
        .filter(|(name, outcome)| match outcome {
            Outcome::Pass => name.starts_with("Refused_"),
            Outcome::NotRun(why) => {
                !name.starts_with("Refused_") || !why.contains("rendered content of report RTC Word")
            }
            _ => true,
        })
        .collect();
    assert!(wrong.is_empty(), "{wrong:#?}");
}
