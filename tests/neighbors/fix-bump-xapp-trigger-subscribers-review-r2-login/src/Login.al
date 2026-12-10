// Neighbor app of al-runner PR 10286 round 2: corpus PR 1942 tests/al-language-login-session/LoginCaptionBinding.al as
// measured, plus LoginBind_E (an own-area CaptionClass expression on the Card while the login's caption subscriber is bound,
// which 1942 does not measure: main's path).
codeunit 80925 "MLC Cap Log"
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

    // The static resolver: logs every MLC* area, answers MLCC* with R[expr].
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Caption Class", 'OnResolveCaptionClass', '', true, true)]
    local procedure OnResolve(CaptionArea: Text; CaptionExpr: Text; Language: Integer; var Caption: Text; var Resolved: Boolean)
    begin
        if not CaptionArea.StartsWith('MLC') then
            exit;
        Calls += '(st:' + CaptionArea + '|' + CaptionExpr + ')';
        if CaptionArea.StartsWith('MLCC') then begin
            Caption := 'R[' + CaptionExpr + ']';
            Resolved := true;
        end;
    end;
}

// The manual caption subscriber the login binds: answers MLCM* with M[expr], logs every MLC* area.
codeunit 80926 "MLC Cap Login Sub"
{
    EventSubscriberInstance = Manual;

    var
        Log: Codeunit "MLC Cap Log";

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Caption Class", 'OnResolveCaptionClass', '', true, true)]
    local procedure OnResolve(CaptionArea: Text; CaptionExpr: Text; Language: Integer; var Caption: Text; var Resolved: Boolean)
    begin
        if not CaptionArea.StartsWith('MLC') then
            exit;
        Log.Add('(m:' + CaptionArea + '|' + CaptionExpr + '|' + Format(Resolved) + ')');
        if CaptionArea.StartsWith('MLCM') then begin
            Caption := 'M[' + CaptionExpr + ']';
            Resolved := true;
        end;
    end;
}

// The login binder, shaped like Base Application's "API - Upd. Ref. Fields Binder": SingleInstance, binds a held instance at login.
codeunit 80927 "MLC Login Binder"
{
    SingleInstance = true;

    var
        Held: Codeunit "MLC Cap Login Sub";
        LoginRuns: Integer;
        BoundAtLogin: Boolean;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure BindAtLogin()
    begin
        LoginRuns += 1;
        BoundAtLogin := BindSubscription(Held);
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('logins %1 bound %2', LoginRuns, BoundAtLogin));
    end;

    procedure UnbindAndClear(): Boolean
    var
        Ok: Boolean;
    begin
        Ok := UnbindSubscription(Held);
        Clear(Held);
        exit(Ok);
    end;
}

table 80928 "MLC Cap Row A"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; "Dimension 1"; Decimal) { CaptionClass = 'MLCMA,2,1'; }
        field(3; "Not Shown"; Decimal) { CaptionClass = 'MLCMAN,2,1'; }
    }

    keys { key(PK; Id) { Clustered = true; } }
}

page 80928 "MLC Cap Card A"
{
    PageType = Card;
    SourceTable = "MLC Cap Row A";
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

table 80929 "MLC Cap Row B"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; "Dimension 1"; Decimal) { CaptionClass = 'MLCCB,2,1'; }
        field(3; "Not Shown"; Decimal) { CaptionClass = 'MLCCBN,2,1'; }
    }

    keys { key(PK; Id) { Clustered = true; } }
}

page 80929 "MLC Cap Card B"
{
    PageType = Card;
    SourceTable = "MLC Cap Row B";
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

table 80930 "MLC Cap Row C"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; "Dimension 1"; Decimal) { CaptionClass = 'MLCMC,2,1'; }
        field(3; "Not Shown"; Decimal) { CaptionClass = 'MLCMCN,2,1'; }
    }

    keys { key(PK; Id) { Clustered = true; } }
}

page 80930 "MLC Cap Card C"
{
    PageType = Card;
    SourceTable = "MLC Cap Row C";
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

table 80931 "MLC Cap Row D"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; "Dimension 1"; Decimal) { CaptionClass = 'MLCMD,2,1'; }
        field(3; "Not Shown"; Decimal) { CaptionClass = 'MLCMDN,2,1'; }
    }

    keys { key(PK; Id) { Clustered = true; } }
}

page 80931 "MLC Cap Card D"
{
    PageType = Card;
    SourceTable = "MLC Cap Row D";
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

table 80933 "MLC Cap Expr Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Dyn; Decimal) { Caption = 'Dyn Caption'; CaptionClass = DynCc(); }
    }

    keys { key(PK; Id) { Clustered = true; } }

    local procedure DynCc(): Text
    begin
        exit('MLCME,2,1');
    end;
}

page 80933 "MLC Cap Expr Card"
{
    PageType = Card;
    SourceTable = "MLC Cap Expr Row";
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { ApplicationArea = All; }
            field(Dyn; Rec.Dyn) { ApplicationArea = All; }
        }
    }
}

codeunit 80932 "MLC Login Bound Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "MLC Cap Log";
        Binder: Codeunit "MLC Login Binder";

    [Test]
    procedure LoginBind_A_LoginSubscriberAnswers()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "MLC Cap Row A";
        Card: TestPage "MLC Cap Card A";
        Own: Codeunit "MLC Cap Login Sub";
        Got: Text;
    begin
        Observer.Observe('binder', Binder.State());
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
        Observer.Expect('binder', 'logins 1 bound Yes');
        Observer.Expect('open', '(st:MLCMA|2,1)(m:MLCMA|2,1|No)(st:MLCMAN|2,1)(m:MLCMAN|2,1|No)');
        Observer.Expect('first', '[M[2,1]] none');
        Observer.Expect('second', '[M[2,1]] none');
        Observer.Expect('close', 'none');
        Observer.Expect('FieldCaption', '[M[2,1]] none');
        Observer.Expect('not shown', '[M[2,1]] none');
        Observer.Verify();
    end;

    [Test]
    procedure LoginBind_B_LoginSubscriberDoesNotAnswer()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "MLC Cap Row B";
        Card: TestPage "MLC Cap Card B";
        Own: Codeunit "MLC Cap Login Sub";
        Got: Text;
    begin
        Observer.Observe('binder', Binder.State());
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
        Observer.Expect('binder', 'logins 1 bound Yes');
        Observer.Expect('open', '(st:MLCCB|2,1)(m:MLCCB|2,1|Yes)(st:MLCCBN|2,1)(m:MLCCBN|2,1|Yes)');
        Observer.Expect('first', '[R[2,1]] none');
        Observer.Expect('second', '[R[2,1]] none');
        Observer.Expect('close', 'none');
        Observer.Expect('FieldCaption', '[R[2,1]] none');
        Observer.Expect('not shown', '[R[2,1]] none');
        Observer.Verify();
    end;

    [Test]
    procedure LoginBind_E_ExpressionWithLoginSubscriber()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "MLC Cap Expr Row";
        Card: TestPage "MLC Cap Expr Card";
        Got: Text;
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Log.Take();
        Card.OpenEdit();
        Observer.Observe('open', Log.Take());
        Got := Card.Dyn.Caption();
        Observer.Observe('first', '[' + Got + '] ' + Log.Take());
        Card.Close();
        Observer.Expect('open', '(st:MLCME|2,1)(m:MLCME|2,1|No)');
        Observer.Expect('first', '[M[2,1]] none');
        Observer.Verify();
    end;

    [Test]
    procedure LoginBind_C_LoginSubscriberUnbound()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "MLC Cap Row C";
        Card: TestPage "MLC Cap Card C";
        Own: Codeunit "MLC Cap Login Sub";
        Got: Text;
    begin
        Observer.Observe('binder', Binder.State());
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Observer.Observe('unbind', Format(Binder.UnbindAndClear()));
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
        Observer.Expect('binder', 'logins 1 bound Yes');
        Observer.Expect('unbind', 'Yes');
        Observer.Expect('open', '(st:MLCMC|2,1)(st:MLCMCN|2,1)');
        Observer.Expect('first', '[MLCMC,2,1] none');
        Observer.Expect('second', '[MLCMC,2,1] none');
        Observer.Expect('close', 'none');
        Observer.Expect('FieldCaption', '[MLCMC,2,1] none');
        Observer.Expect('not shown', '[MLCMCN,2,1] none');
        Observer.Verify();
    end;

    [Test]
    procedure LoginBind_D_UnboundThenNewInstanceBound()
    var
        Observer: Codeunit "Probe Observer";
        Row: Record "MLC Cap Row D";
        Card: TestPage "MLC Cap Card D";
        Own: Codeunit "MLC Cap Login Sub";
        Got: Text;
    begin
        Observer.Observe('binder', Binder.State());
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Observer.Observe('unbind', Format(Binder.UnbindAndClear()));
        Observer.Observe('bind own', Format(BindSubscription(Own)));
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
        Observer.Expect('binder', 'logins 1 bound Yes');
        Observer.Expect('unbind', 'Yes');
        Observer.Expect('bind own', 'Yes');
        Observer.Expect('open', '(st:MLCMD|2,1)(m:MLCMD|2,1|No)(st:MLCMDN|2,1)(m:MLCMDN|2,1|No)');
        Observer.Expect('first', '[M[2,1]] none');
        Observer.Expect('second', '[M[2,1]] none');
        Observer.Expect('close', 'none');
        Observer.Expect('FieldCaption', '[M[2,1]] none');
        Observer.Expect('not shown', '[M[2,1]] none');
        Observer.Verify();
    end;
}
