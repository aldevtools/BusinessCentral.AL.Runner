codeunit 80925 "PAF Log"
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

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Caption Class", 'OnResolveCaptionClass', '', true, true)]
    local procedure OnResolve(CaptionArea: Text; CaptionExpr: Text; Language: Integer; var Caption: Text; var Resolved: Boolean)
    begin
        if not CaptionArea.StartsWith('PAF') then
            exit;
        Calls += '(st:' + CaptionArea + '|' + CaptionExpr + ')';
        Caption := 'R[' + CaptionExpr + ']';
        Resolved := true;
    end;
}

codeunit 80926 "PAF After Sub"
{
    EventSubscriberInstance = Manual;
    var
        Log: Codeunit "PAF Log";

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"Caption Class", 'OnAfterCaptionClassResolve', '', false, false)]
    local procedure OnAfter(Language: Integer; CaptionExpression: Text; var Caption: Text[1024])
    begin
        if not CaptionExpression.StartsWith('PAF') then
            exit;
        Log.Add('(a:' + CaptionExpression + '|' + Caption + ')');
        Caption := 'A[' + Caption + ']';
    end;
}

codeunit 80927 "PAF Login Binder"
{
    SingleInstance = true;
    var
        Held: Codeunit "PAF After Sub";
        BoundAtLogin: Boolean;

    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure BindAtLogin()
    begin
        BoundAtLogin := BindSubscription(Held);
    end;

    procedure State(): Text
    begin
        exit(Format(BoundAtLogin));
    end;
}

table 80933 "PAF Expr Row"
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
        exit('PAFE,2,1');
    end;
}

page 80933 "PAF Expr Card"
{
    PageType = Card;
    SourceTable = "PAF Expr Row";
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

codeunit 80932 "PAF Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;
    var
        Log: Codeunit "PAF Log";
        Binder: Codeunit "PAF Login Binder";

    [Test]
    procedure Expr_LoginBoundAfterResolveSubscriber()
    var
        Row: Record "PAF Expr Row";
        Card: TestPage "PAF Expr Card";
        Got: Text;
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Log.Take();
        Card.OpenEdit();
        Got := Card.Dyn.Caption();
        Card.Close();
        Error('binder %1 caption [%2] log %3', Binder.State(), Got, Log.Take());
    end;

    // Control that passes on both binaries, so the tool compares the app.
    [Test]
    procedure Ctl_Passes()
    begin
    end;
}
