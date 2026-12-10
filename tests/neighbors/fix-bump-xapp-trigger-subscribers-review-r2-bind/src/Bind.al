// Neighbor app of al-runner PR 10286 round 2: corpus PR 1942 tests/al-language/record/captions/CaptionClassOwnAreaBinding.al as measured, plus
// Bind_F (a test-bound OnAfterCaptionClassResolve subscriber, which 1942 does not measure: main's path).
// BC Documentation: https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/properties/devenv-captionclass-property
//   and https://learn.microsoft.com/en-us/dynamics365/business-central/dev-itpro/developer/methods-auto/session/session-bindsubscription-method
// Scope: in-scope
// Fixtures used: Probe Observer (69160); own log and OnResolveCaptionClass subscriber 76332 (SingleInstance, used only by test codeunit
//   76336), manual subscribers 76333-76335, tables 76332-76337, pages 76332-76336.
// local object: the CaptionClass expression and the subscribers bound around it are the thing under test (standing rule 2).
// Probe (review of al-runner PR 10286, finding M1): CaptionClassOwnArea.al:587 (OwnArea_Issue7410_Card_LiteralCaptionReadTwice) measured a
//   Card over a field with a literal own area in a session whose only manual binding is the one Base Application's
//   "API - Upd. Ref. Fields Binder" makes at login (subscribers of table events). Each test here changes one fact: what the TEST binds
//   before the open. A: nothing (the pin's session). B: a manual subscriber of a table event. C: a manual subscriber of
//   OnResolveCaptionClass that answers the field's area. D: a manual subscriber of OnResolveCaptionClass that never answers (the static
//   subscriber answers). E: the answering manual subscriber, on an area only the static subscriber answers.
//   Per test: the open, Caption() twice, Close, FieldCaption of the shown field and of the field without a control. Each event call is
//   logged as (st:area|expr) for the static subscriber, (m:area|expr|Resolved on entry) and (q:...) for the manual ones.
// Facts: in every cell the open raises OnResolveCaptionClass once per field of the table (also the field without a control) and per bound
//   subscriber, the static subscriber first; the Caption() reads, the Close and FieldCaption after it raise nothing. A bound answering
//   subscriber's caption is the one shown (C); a bound subscriber that does not answer is still called, with Resolved already true (D, E).
// Login-bound OnResolveCaptionClass subscribers: tests/al-language-login-session/LoginCaptionBinding.al.
// Measured on BC 27.5, 28.5 and 29.0 (standalone app, local observe), 2026-12-04.
// BC versions: 27 - 29

codeunit 76332 "CBT Cap Log"
{
    SingleInstance = true;

    var
        Calls: Text;

    procedure Add(Entry: Text)
    begin
        Calls += Entry;
    end;

    procedure Take(): Text
    var
        Result: Text;
    begin
        Result := Calls;
        Calls := '';
        if Result = '' then
            exit('none');
        exit(Result);
    end;

    // The static resolver: logs every CBT* area, answers CBTC* with R[expr].
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Caption Class", 'OnResolveCaptionClass', '', true, true)]
    local procedure OnResolve(CaptionArea: Text; CaptionExpr: Text; Language: Integer; var Caption: Text; var Resolved: Boolean)
    begin
        if not CaptionArea.StartsWith('CBT') then
            exit;
        Calls += '(st:' + CaptionArea + '|' + CaptionExpr + ')';
        if CaptionArea.StartsWith('CBTC') then begin
            Caption := 'R[' + CaptionExpr + ']';
            Resolved := true;
        end;
    end;
}

// A manual subscriber of OnResolveCaptionClass: answers CBTM* with M[expr], logs every CBT* area.
codeunit 76333 "CBT Cap Answering"
{
    EventSubscriberInstance = Manual;

    var
        Log: Codeunit "CBT Cap Log";

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Caption Class", 'OnResolveCaptionClass', '', true, true)]
    local procedure OnResolve(CaptionArea: Text; CaptionExpr: Text; Language: Integer; var Caption: Text; var Resolved: Boolean)
    begin
        if not CaptionArea.StartsWith('CBT') then
            exit;
        Log.Add('(m:' + CaptionArea + '|' + CaptionExpr + '|' + Format(Resolved) + ')');
        if CaptionArea.StartsWith('CBTM') then begin
            Caption := 'M[' + CaptionExpr + ']';
            Resolved := true;
        end;
    end;
}

// A manual subscriber of OnResolveCaptionClass that logs every CBT* area and never answers.
codeunit 76334 "CBT Cap Silent"
{
    EventSubscriberInstance = Manual;

    var
        Log: Codeunit "CBT Cap Log";

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Caption Class", 'OnResolveCaptionClass', '', true, true)]
    local procedure OnResolve(CaptionArea: Text; CaptionExpr: Text; Language: Integer; var Caption: Text; var Resolved: Boolean)
    begin
        if not CaptionArea.StartsWith('CBT') then
            exit;
        Log.Add('(q:' + CaptionArea + '|' + CaptionExpr + '|' + Format(Resolved) + ')');
    end;
}

table 76332 "CBT Watched" { DataClassification = SystemMetadata; fields { field(1; Id; Integer) { } } keys { key(PK; Id) { Clustered = true; } } }

// A manual subscriber of a table event only (the kind of Base Application's "API - Update Referenced Fields").
codeunit 76335 "CBT Table Event Sub"
{
    EventSubscriberInstance = Manual;

    [EventSubscriber(ObjectType::Table, Database::"CBT Watched", 'OnBeforeInsertEvent', '', false, false)]
    local procedure OnBeforeInsertWatched(var Rec: Record "CBT Watched"; RunTrigger: Boolean)
    begin
    end;
}

table 76333 "CBT Cap Row A"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; "Dimension 1"; Decimal) { CaptionClass = 'CBTCA,2,1'; }
        field(3; "Not Shown"; Decimal) { CaptionClass = 'CBTCAN,2,1'; }
    }

    keys { key(PK; Id) { Clustered = true; } }
}

page 76332 "CBT Cap Card A"
{
    PageType = Card;
    SourceTable = "CBT Cap Row A";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
            field("Dimension 1"; Rec."Dimension 1") { ApplicationArea = All; }
        }
    }
}

table 76334 "CBT Cap Row B"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; "Dimension 1"; Decimal) { CaptionClass = 'CBTCB,2,1'; }
        field(3; "Not Shown"; Decimal) { CaptionClass = 'CBTCBN,2,1'; }
    }

    keys { key(PK; Id) { Clustered = true; } }
}

page 76333 "CBT Cap Card B"
{
    PageType = Card;
    SourceTable = "CBT Cap Row B";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
            field("Dimension 1"; Rec."Dimension 1") { ApplicationArea = All; }
        }
    }
}

table 76335 "CBT Cap Row C"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; "Dimension 1"; Decimal) { CaptionClass = 'CBTMC,2,1'; }
        field(3; "Not Shown"; Decimal) { CaptionClass = 'CBTMCN,2,1'; }
    }

    keys { key(PK; Id) { Clustered = true; } }
}

page 76334 "CBT Cap Card C"
{
    PageType = Card;
    SourceTable = "CBT Cap Row C";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
            field("Dimension 1"; Rec."Dimension 1") { ApplicationArea = All; }
        }
    }
}

table 76336 "CBT Cap Row D"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; "Dimension 1"; Decimal) { CaptionClass = 'CBTCD,2,1'; }
        field(3; "Not Shown"; Decimal) { CaptionClass = 'CBTCDN,2,1'; }
    }

    keys { key(PK; Id) { Clustered = true; } }
}

page 76335 "CBT Cap Card D"
{
    PageType = Card;
    SourceTable = "CBT Cap Row D";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
            field("Dimension 1"; Rec."Dimension 1") { ApplicationArea = All; }
        }
    }
}

table 76337 "CBT Cap Row E"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; "Dimension 1"; Decimal) { CaptionClass = 'CBTCE,2,1'; }
        field(3; "Not Shown"; Decimal) { CaptionClass = 'CBTCEN,2,1'; }
    }

    keys { key(PK; Id) { Clustered = true; } }
}

page 76336 "CBT Cap Card E"
{
    PageType = Card;
    SourceTable = "CBT Cap Row E";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
            field("Dimension 1"; Rec."Dimension 1") { ApplicationArea = All; }
        }
    }
}

// A manual subscriber of OnAfterCaptionClassResolve that logs every CBT* text and changes nothing.
codeunit 76338 "CBT Cap After"
{
    EventSubscriberInstance = Manual;

    var
        Log: Codeunit "CBT Cap Log";

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Caption Class", 'OnAfterCaptionClassResolve', '', true, true)]
    local procedure OnAfter(Language: Integer; CaptionExpression: Text; var Caption: Text[1024])
    begin
        if CaptionExpression.StartsWith('CBT') then
            Log.Add('(a:' + CaptionExpression + ')');
    end;
}

table 76338 "CBT Cap Row F"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; "Dimension 1"; Decimal) { CaptionClass = 'CBTCF,2,1'; }
        field(3; "Not Shown"; Decimal) { CaptionClass = 'CBTCFN,2,1'; }
    }

    keys { key(PK; Id) { Clustered = true; } }
}

page 76338 "CBT Cap Card F"
{
    PageType = Card;
    SourceTable = "CBT Cap Row F";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
            field("Dimension 1"; Rec."Dimension 1") { ApplicationArea = All; }
        }
    }
}

codeunit 76336 "CBT Test Bound Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "CBT Cap Log";

    [Test]
    procedure Bind_A_NothingBoundByTheTest()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "CBT Cap Row A";
        Card: TestPage "CBT Cap Card A";
        TableSub: Codeunit "CBT Table Event Sub";
        Answering: Codeunit "CBT Cap Answering";
        Silent: Codeunit "CBT Cap Silent";
        Got: Text;
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Log.Take();
        Card.OpenEdit();
        Observer.Observe('open', Log.Take());
        Got := Card."Dimension 1".Caption();
        Observer.Observe('first', '[' + Got + '] ' + Log.Take());
        Got := Card."Dimension 1".Caption();
        Observer.Observe('second', '[' + Got + '] ' + Log.Take());
        Card.Close();
        Observer.Observe('close', Log.Take());
        Got := Row.FieldCaption("Dimension 1");
        Observer.Observe('FieldCaption', '[' + Got + '] ' + Log.Take());
        Got := Row.FieldCaption("Not Shown");
        Observer.Observe('not shown', '[' + Got + '] ' + Log.Take());
        Observer.Expect('open', '(st:CBTCA|2,1)(st:CBTCAN|2,1)');
        Observer.Expect('first', '[R[2,1]] none');
        Observer.Expect('second', '[R[2,1]] none');
        Observer.Expect('close', 'none');
        Observer.Expect('FieldCaption', '[R[2,1]] none');
        Observer.Expect('not shown', '[R[2,1]] none');
        Observer.Verify();
    end;

    [Test]
    procedure Bind_B_TestBindsTableEventSubscriber()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "CBT Cap Row B";
        Card: TestPage "CBT Cap Card B";
        TableSub: Codeunit "CBT Table Event Sub";
        Answering: Codeunit "CBT Cap Answering";
        Silent: Codeunit "CBT Cap Silent";
        Got: Text;
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        BindSubscription(TableSub);
        Log.Take();
        Card.OpenEdit();
        Observer.Observe('open', Log.Take());
        Got := Card."Dimension 1".Caption();
        Observer.Observe('first', '[' + Got + '] ' + Log.Take());
        Got := Card."Dimension 1".Caption();
        Observer.Observe('second', '[' + Got + '] ' + Log.Take());
        Card.Close();
        Observer.Observe('close', Log.Take());
        Got := Row.FieldCaption("Dimension 1");
        Observer.Observe('FieldCaption', '[' + Got + '] ' + Log.Take());
        Got := Row.FieldCaption("Not Shown");
        Observer.Observe('not shown', '[' + Got + '] ' + Log.Take());
        Observer.Expect('open', '(st:CBTCB|2,1)(st:CBTCBN|2,1)');
        Observer.Expect('first', '[R[2,1]] none');
        Observer.Expect('second', '[R[2,1]] none');
        Observer.Expect('close', 'none');
        Observer.Expect('FieldCaption', '[R[2,1]] none');
        Observer.Expect('not shown', '[R[2,1]] none');
        Observer.Verify();
    end;

    [Test]
    procedure Bind_C_TestBindsAnsweringCaptionSubscriber()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "CBT Cap Row C";
        Card: TestPage "CBT Cap Card C";
        TableSub: Codeunit "CBT Table Event Sub";
        Answering: Codeunit "CBT Cap Answering";
        Silent: Codeunit "CBT Cap Silent";
        Got: Text;
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        BindSubscription(Answering);
        Log.Take();
        Card.OpenEdit();
        Observer.Observe('open', Log.Take());
        Got := Card."Dimension 1".Caption();
        Observer.Observe('first', '[' + Got + '] ' + Log.Take());
        Got := Card."Dimension 1".Caption();
        Observer.Observe('second', '[' + Got + '] ' + Log.Take());
        Card.Close();
        Observer.Observe('close', Log.Take());
        Got := Row.FieldCaption("Dimension 1");
        Observer.Observe('FieldCaption', '[' + Got + '] ' + Log.Take());
        Got := Row.FieldCaption("Not Shown");
        Observer.Observe('not shown', '[' + Got + '] ' + Log.Take());
        Observer.Expect('open', '(st:CBTMC|2,1)(m:CBTMC|2,1|No)(st:CBTMCN|2,1)(m:CBTMCN|2,1|No)');
        Observer.Expect('first', '[M[2,1]] none');
        Observer.Expect('second', '[M[2,1]] none');
        Observer.Expect('close', 'none');
        Observer.Expect('FieldCaption', '[M[2,1]] none');
        Observer.Expect('not shown', '[M[2,1]] none');
        Observer.Verify();
    end;

    [Test]
    procedure Bind_D_TestBindsSilentCaptionSubscriber()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "CBT Cap Row D";
        Card: TestPage "CBT Cap Card D";
        TableSub: Codeunit "CBT Table Event Sub";
        Answering: Codeunit "CBT Cap Answering";
        Silent: Codeunit "CBT Cap Silent";
        Got: Text;
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        BindSubscription(Silent);
        Log.Take();
        Card.OpenEdit();
        Observer.Observe('open', Log.Take());
        Got := Card."Dimension 1".Caption();
        Observer.Observe('first', '[' + Got + '] ' + Log.Take());
        Got := Card."Dimension 1".Caption();
        Observer.Observe('second', '[' + Got + '] ' + Log.Take());
        Card.Close();
        Observer.Observe('close', Log.Take());
        Got := Row.FieldCaption("Dimension 1");
        Observer.Observe('FieldCaption', '[' + Got + '] ' + Log.Take());
        Got := Row.FieldCaption("Not Shown");
        Observer.Observe('not shown', '[' + Got + '] ' + Log.Take());
        Observer.Expect('open', '(st:CBTCD|2,1)(q:CBTCD|2,1|Yes)(st:CBTCDN|2,1)(q:CBTCDN|2,1|Yes)');
        Observer.Expect('first', '[R[2,1]] none');
        Observer.Expect('second', '[R[2,1]] none');
        Observer.Expect('close', 'none');
        Observer.Expect('FieldCaption', '[R[2,1]] none');
        Observer.Expect('not shown', '[R[2,1]] none');
        Observer.Verify();
    end;

    [Test]
    procedure Bind_E_AnsweringSubscriberOtherArea()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "CBT Cap Row E";
        Card: TestPage "CBT Cap Card E";
        TableSub: Codeunit "CBT Table Event Sub";
        Answering: Codeunit "CBT Cap Answering";
        Silent: Codeunit "CBT Cap Silent";
        Got: Text;
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        BindSubscription(Answering);
        Log.Take();
        Card.OpenEdit();
        Observer.Observe('open', Log.Take());
        Got := Card."Dimension 1".Caption();
        Observer.Observe('first', '[' + Got + '] ' + Log.Take());
        Got := Card."Dimension 1".Caption();
        Observer.Observe('second', '[' + Got + '] ' + Log.Take());
        Card.Close();
        Observer.Observe('close', Log.Take());
        Got := Row.FieldCaption("Dimension 1");
        Observer.Observe('FieldCaption', '[' + Got + '] ' + Log.Take());
        Got := Row.FieldCaption("Not Shown");
        Observer.Observe('not shown', '[' + Got + '] ' + Log.Take());
        Observer.Expect('open', '(st:CBTCE|2,1)(m:CBTCE|2,1|Yes)(st:CBTCEN|2,1)(m:CBTCEN|2,1|Yes)');
        Observer.Expect('first', '[R[2,1]] none');
        Observer.Expect('second', '[R[2,1]] none');
        Observer.Expect('close', 'none');
        Observer.Expect('FieldCaption', '[R[2,1]] none');
        Observer.Expect('not shown', '[R[2,1]] none');
        Observer.Verify();
    end;

    [Test]
    procedure Bind_F_TestBindsAfterResolveSubscriber()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "CBT Cap Row F";
        Card: TestPage "CBT Cap Card F";
        After: Codeunit "CBT Cap After";
        Got: Text;
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        BindSubscription(After);
        Log.Take();
        Card.OpenEdit();
        Observer.Observe('open', Log.Take());
        Got := Card."Dimension 1".Caption();
        Observer.Observe('first', '[' + Got + '] ' + Log.Take());
        Got := Card."Dimension 1".Caption();
        Observer.Observe('second', '[' + Got + '] ' + Log.Take());
        Card.Close();
        Observer.Expect('open', '(st:CBTCF|2,1)(a:CBTCF,2,1)(st:CBTCFN|2,1)(a:CBTCFN,2,1)');
        Observer.Expect('first', '[R[2,1]] none');
        Observer.Expect('second', '[R[2,1]] none');
        Observer.Verify();
    end;
}
