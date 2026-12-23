// A page's or a report's event with a by-value record parameter, where the publisher's record was switched with
// ChangeCompany or is the Rec of a page opened through RunPageLink: no cell measures these, so the copy keeps main's
// view (al-runner issue 10586). The ChangeCompany reads run, as on main. The RunPageLink read is refused on main and
// head alike.
table 51290 "BVK Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[20]) { }
    }

    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 51291 "BVK Head"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Name; Text[20]) { }
    }

    keys
    {
        key(PK; Name) { Clustered = true; }
    }
}

codeunit 51292 "BVK Log"
{
    SingleInstance = true;

    var
        Seen: Text;

    procedure Put(Value: Text)
    begin
        Seen += Value;
    end;

    procedure Take() Value: Text
    begin
        Value := Seen;
        Seen := '';
    end;
}

page 51293 "BVK Page Pub"
{
    procedure Raise(var Row: Record "BVK Row")
    begin
        OnPageRow(Row);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnPageRow(Row: Record "BVK Row")
    begin
    end;
}

report 51294 "BVK Report Pub"
{
    ProcessingOnly = true;

    procedure Raise(var Row: Record "BVK Row")
    begin
        OnReportRow(Row);
    end;

    [IntegrationEvent(false, false)]
    local procedure OnReportRow(Row: Record "BVK Row")
    begin
    end;
}

page 51295 "BVK Part"
{
    PageType = List;
    SourceTable = "BVK Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { ApplicationArea = All; }
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(Raise)
            {
                ApplicationArea = All;

                trigger OnAction()
                begin
                    OnPartRow(Rec);
                end;
            }
        }
    }

    [IntegrationEvent(false, false)]
    local procedure OnPartRow(Row: Record "BVK Row")
    begin
    end;
}

page 51296 "BVK Card"
{
    PageType = Card;
    SourceTable = "BVK Head";

    layout
    {
        area(Content)
        {
            field(Name; Rec.Name) { ApplicationArea = All; }
        }
    }

    actions
    {
        area(Processing)
        {
            action(OpenLines)
            {
                ApplicationArea = All;
                RunObject = page "BVK Part";
                RunPageLink = Name = field(Name);
            }
        }
    }
}

codeunit 51297 "BVK Sub"
{
    [EventSubscriber(ObjectType::Page, Page::"BVK Page Pub", 'OnPageRow', '', false, false)]
    local procedure HPage(Row: Record "BVK Row")
    begin
        Log.Put(StrSubstNo('f={%1} n=%2', Row.GetFilters(), Row.Count()));
    end;

    [EventSubscriber(ObjectType::Report, Report::"BVK Report Pub", 'OnReportRow', '', false, false)]
    local procedure HReport(Row: Record "BVK Row")
    begin
        Log.Put(StrSubstNo('f={%1} n=%2', Row.GetFilters(), Row.Count()));
    end;

    [EventSubscriber(ObjectType::Page, Page::"BVK Part", 'OnPartRow', '', false, false)]
    local procedure HPart(Row: Record "BVK Row")
    begin
        Row.FilterGroup(4);
        Log.Put(StrSubstNo('g4={%1}', Row.GetFilters()));
        Row.FilterGroup(0);
        Log.Put(StrSubstNo(' n=%1', Row.Count()));
    end;

    var
        Log: Codeunit "BVK Log";
}

codeunit 51298 "BVK Other Publisher Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "BVK Log";

    local procedure Seed(var Row: Record "BVK Row")
    begin
        Row.DeleteAll();
        AddRow(Row, 1, 'A');
        AddRow(Row, 2, 'B');
        AddRow(Row, 3, 'A');
    end;

    local procedure AddRow(var Row: Record "BVK Row"; Id: Integer; Name: Text[20])
    begin
        Row.Init();
        Row.Id := Id;
        Row.Name := Name;
        Row.Insert();
    end;

    local procedure OtherCompany(var Row: Record "BVK Row")
    var
        Company: Record Company;
    begin
        if not Company.Get('BVK OTHER') then begin
            Company.Name := 'BVK OTHER';
            Company.Insert();
            Commit();
        end;
        Row.ChangeCompany('BVK OTHER');
        Seed(Row);
        Row.SetRange(Name, 'A');
    end;

    local procedure Check(Expected: Text)
    var
        Actual: Text;
    begin
        Actual := Log.Take();
        if Actual <> Expected then
            Error('got %1', Actual);
    end;

    [Test]
    procedure PagePublisher_ChangeCompany()
    var
        Row: Record "BVK Row";
        Publisher: Page "BVK Page Pub";
    begin
        Log.Take();
        OtherCompany(Row);
        Publisher.Raise(Row);
        Check('f={Name: A} n=2');
    end;

    [Test]
    procedure ReportPublisher_ChangeCompany()
    var
        Row: Record "BVK Row";
        Publisher: Report "BVK Report Pub";
    begin
        Log.Take();
        OtherCompany(Row);
        Publisher.Raise(Row);
        Check('f={Name: A} n=2');
    end;

    [Test]
    procedure PagePublisher_PageLink()
    var
        Row: Record "BVK Row";
        Head: Record "BVK Head";
        Card: TestPage "BVK Card";
        Lines: TestPage "BVK Part";
    begin
        Log.Take();
        Seed(Row);
        Head.DeleteAll();
        Head.Name := 'A';
        Head.Insert();
        Card.OpenView();
        Lines.Trap();
        Card.OpenLines.Invoke();
        Lines.Raise.Invoke();
        Check('g4={Name: A} n=2');
    end;
}
