page 78496 "CRD ListPart 3"
{
    PageType = ListPart;
    SourceTable = "CRD Row";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Name; Rec.Name) { ApplicationArea = All; }
            }
        }
    }

    var
        Log: Codeunit "CRD Log";

    trigger OnAfterGetRecord()
    begin
        Log.Add('K' + Rec."No.");
    end;
}

page 78497 "CRD Three Parts"
{
    PageType = Document;
    SourceTable = "CRD Host";
    ApplicationArea = All;

    layout
    {
        area(Content)
        {
            field("No."; Rec."No.") { ApplicationArea = All; }
            part(Lines; "CRD ListPart G")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
            part(More; "CRD ListPart 2")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
            part(Third; "CRD ListPart 3")
            {
                ApplicationArea = All;
                SubPageLink = "Host No." = field("No.");
            }
        }
    }

    var
        Log: Codeunit "CRD Log";

    trigger OnQueryClosePage(CloseAction: Action): Boolean
    begin
        Log.Add('q' + Rec."No.");
        exit(true);
    end;

    trigger OnClosePage()
    begin
        Log.Add('x' + Rec."No.");
    end;
}

codeunit 78448 "CRD Three Parts Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Row: Record "CRD Row";
        Host: Record "CRD Host";
        Observer: Codeunit "Probe Observer";
        Log: Codeunit "CRD Log";

    [Test]
    procedure ThreeParts_AllNext()
    var
        P: TestPage "CRD Three Parts";
    begin
        Seed();
        P.OpenEdit();
        P.Close();
        Log.Take();
        P.OpenEdit();
        Observer.Observe('open', Log.Take());
        Observer.Observe('Lines', Format(P.Lines.Next()));
        Observer.Observe('More', Format(P.More.Next()));
        Observer.Observe('Third', Format(P.Third.Next()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P.Lines."No.".Value());
        Observer.Observe('at', P.More."No.".Value());
        Observer.Observe('at', P.Third."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA HA HB HA KA KB KA; Lines=Yes; More=Yes; Third=Yes; calls=; at=B; at=B; at=B; close=KB HB GB qH1 xH1');
    end;

    [Test]
    procedure ThreeParts_AllLast()
    var
        P: TestPage "CRD Three Parts";
    begin
        Seed();
        P.OpenEdit();
        P.Close();
        Log.Take();
        P.OpenEdit();
        Observer.Observe('open', Log.Take());
        Observer.Observe('Lines', Format(P.Lines.Last()));
        Observer.Observe('More', Format(P.More.Last()));
        Observer.Observe('Third', Format(P.Third.Last()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P.Lines."No.".Value());
        Observer.Observe('at', P.More."No.".Value());
        Observer.Observe('at', P.Third."No.".Value());
        P.Close();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA HA HB HA KA KB KA; Lines=Yes; More=Yes; Third=Yes; calls=; at=B; at=B; at=B; close=KB HB GB qH1 xH1');
    end;

    [Test]
    procedure ThreeParts_AllNext_OK()
    var
        P: TestPage "CRD Three Parts";
    begin
        Seed();
        P.OpenEdit();
        P.Close();
        Log.Take();
        P.OpenEdit();
        Observer.Observe('open', Log.Take());
        Observer.Observe('Lines', Format(P.Lines.Next()));
        Observer.Observe('More', Format(P.More.Next()));
        Observer.Observe('Third', Format(P.Third.Next()));
        Observer.Observe('calls', Log.Take());
        Observer.Observe('at', P.Lines."No.".Value());
        Observer.Observe('at', P.More."No.".Value());
        Observer.Observe('at', P.Third."No.".Value());
        P.OK().Invoke();
        Observer.Observe('close', Log.Take());
        Observer.Check('open=GA GB GA HA HB HA KA KB KA; Lines=Yes; More=Yes; Third=Yes; calls=; at=B; at=B; at=B; close=KB HB GB qH1 xH1');
    end;

    local procedure Seed()
    begin
        Observer.Discard();
        Row.DeleteAll();
        Host.DeleteAll();
        AddRow('A', 'H1');
        AddRow('B', 'H1');
        Host.Init();
        Host."No." := 'H1';
        Host.Insert();
        Log.Take();
    end;

    local procedure AddRow(No: Code[10]; HostNo: Code[10])
    begin
        Row.Init();
        Row."No." := No;
        Row.Name := 'n' + No;
        Row."Host No." := HostNo;
        Row.Insert();
    end;
}
