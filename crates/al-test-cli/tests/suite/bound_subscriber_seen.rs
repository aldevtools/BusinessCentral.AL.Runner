//! A Manual subscriber to a platform event the runtime does not raise everywhere is seen by the test while it is bound,
//! whoever bound it (`Session::unraised_seen`, al-runner issue 12564). Here the test codeunit names neither the subscriber's
//! codeunit nor its log: a helper codeunit binds the one and reads the other. Before the fix such a test ran as if nothing
//! subscribed: a false pass. One test per reader of the rule: a report save, the CaptionClassTranslate statement, AutoFormat.

use al_testkit::outcomes_in;
use al_testrun::Outcome;

const SRC: &str = r#"
table 69500 "BSS Row"
{
    fields { field(1; Id; Integer) { } field(2; Amount; Decimal) { } field(3; Data; Blob) { } }
    keys { key(PK; Id) { Clustered = true; } }
}
page 69501 "BSS List"
{
    PageType = List; SourceTable = "BSS Row"; ApplicationArea = All; UsageCategory = None;
    layout { area(Content) { repeater(Rows) { field(AmountCtl; Rec.Amount) { ApplicationArea = All; AutoFormatType = 1; AutoFormatExpression = ''; } } } }
}
report 69502 "BSS Word"
{
    UsageCategory = None;
    DefaultRenderingLayout = WordOne;
    dataset { dataitem(T; "BSS Row") { column(Id; Id) { } } }
    rendering { layout(WordOne) { Type = Word; LayoutFile = 'BssWord.docx'; } }
}
codeunit 69503 "BSS Log"
{
    SingleInstance = true;
    var Lines: Text;
    procedure Add(L: Text) begin Lines += L + ';'; end;
    procedure Take(): Text var T: Text; begin T := Lines; Lines := ''; exit(T); end;
}
codeunit 69504 "BSS Ready Sub"
{
    EventSubscriberInstance = Manual;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Reporting Triggers", 'OnDocumentReady', '', false, false)]
    local procedure OnReady(ObjectId: Integer; ObjectPayload: JsonObject; DocumentStream: InStream; var TargetStream: OutStream; var Success: Boolean)
    var L: Codeunit "BSS Log";
    begin
        L.Add('ready');
    end;
}
codeunit 69505 "BSS Caption Sub"
{
    EventSubscriberInstance = Manual;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"UI Helper Triggers", 'CaptionClassTranslate', '', false, false)]
    local procedure T(Language: Integer; CaptionExpr: Text[1024]; var Translation: Text[1024])
    var L: Codeunit "BSS Log";
    begin
        L.Add(CaptionExpr);
    end;
}
codeunit 69506 "BSS Format Sub"
{
    EventSubscriberInstance = Manual;
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"UI Helper Triggers", AutoFormatTranslate, '', false, false)]
    local procedure Write(AutoFormatType: Integer; AutoFormatExpr: Text[80]; var Translation: Text[80])
    var L: Codeunit "BSS Log";
    begin
        L.Add('format');
        Translation := '<Precision,1:1><Standard Format,0>';
    end;
}
codeunit 69507 "BSS Help"
{
    var
        Ready: Codeunit "BSS Ready Sub";
        Caption: Codeunit "BSS Caption Sub";
        Fmt: Codeunit "BSS Format Sub";

    procedure Bind() begin BindSubscription(Ready); BindSubscription(Caption); BindSubscription(Fmt); end;
    procedure Unbind() begin if UnbindSubscription(Ready) then; if UnbindSubscription(Caption) then; if UnbindSubscription(Fmt) then; end;
    procedure Log(): Text var L: Codeunit "BSS Log"; begin exit(L.Take()); end;
    // An earlier test may have left a binding: the test codeunit's globals live across its tests.
    procedure Reset() begin Unbind(); Log(); end;
}
codeunit 69509 T
{
    Subtype = Test;
    var Help: Codeunit "BSS Help";

    local procedure Check(Want: Text; Got: Text) begin if Want <> Got then Error('want [%1] got [%2]', Want, Got); end;
    local procedure Save()
    var R: Record "BSS Row"; Tmp: Record "BSS Row" temporary; Out: OutStream;
    begin
        // A run without a row writes no Html.
        R.DeleteAll();
        R.Id := 1;
        R.Insert();
        Tmp.Data.CreateOutStream(Out);
        Report.SaveAs(Report::"BSS Word", '', ReportFormat::Html, Out);
    end;
    local procedure ShowAmount()
    var R: Record "BSS Row"; L: TestPage "BSS List";
    begin
        R.DeleteAll();
        R.Id := 1;
        R.Amount := 1234.5;
        R.Insert();
        L.OpenEdit();
        Check('1,234.50', L.AmountCtl.Value());
    end;

    [Test] procedure SaveBound() begin Help.Reset(); Help.Bind(); Save(); Check('ready;', Help.Log()); end;
    [Test] procedure SaveUnbound() begin Help.Reset(); Save(); Check('', Help.Log()); end;
    [Test] procedure SaveAfterUnbind() begin Help.Reset(); Help.Bind(); Help.Unbind(); Save(); Check('', Help.Log()); end;

    [Test] procedure CaptionBound() begin Help.Reset(); Help.Bind(); Check('One', CaptionClassTranslate('3,One')); Check('3,One;', Help.Log()); end;
    [Test] procedure CaptionUnbound() begin Help.Reset(); Check('Two', CaptionClassTranslate('3,Two')); Check('Two', CaptionClassTranslate('3,Two')); Check('', Help.Log()); end;
    [Test] procedure CaptionTranslatedBeforeTheBind() begin Help.Reset(); Check('Three', CaptionClassTranslate('3,Three')); Help.Bind(); Check('Three', CaptionClassTranslate('3,Three')); end;

    [Test] procedure FormatBound() begin Help.Reset(); Help.Bind(); ShowAmount(); end;
    [Test] procedure FormatUnbound() begin Help.Reset(); ShowAmount(); end;
}
"#;

#[test]
fn a_manual_subscriber_a_helper_binds_is_seen_only_while_bound() {
    let out = outcomes_in(SRC, "T");
    let get = |name: &str| out.iter().find(|(t, _)| t == name).map(|(_, o)| o.clone()).unwrap();
    let refused = |name: &str, want: &str| {
        let o = get(name);
        assert!(
            matches!(&o, Outcome::NotRun(why) if why.contains(want)),
            "{name}: {o:?}"
        );
    };
    for name in ["SaveUnbound", "SaveAfterUnbind", "CaptionUnbound", "FormatUnbound"] {
        assert_eq!(get(name), Outcome::Pass, "{name}");
    }
    refused("SaveBound", "a subscriber to OnDocumentReady");
    refused("FormatBound", "\"BSS Format Sub\"");
    // The statement raises the event (corpus:"LT P114 Global Events"/P114_CaptionClassTranslateCall).
    assert_eq!(get("CaptionBound"), Outcome::Pass);
    refused("CaptionTranslatedBeforeTheBind", "text translated before");
}
