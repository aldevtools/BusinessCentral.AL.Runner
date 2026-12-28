table 50100 "GFN Nb Row"
{
    fields
    {
        field(1; "Entry No"; Integer) { }
        field(2; "Owner's Note"; Text[50]) { }
        field(3; Choice; Option) { OptionMembers = Alpha,Beta; }
    }
    keys
    {
        key(PK; "Entry No") { }
    }
}

page 50100 "GFN Nb Rows"
{
    PageType = List;
    SourceTable = "GFN Nb Row";

    layout
    {
        area(Content)
        {
            repeater(Lines)
            {
                field("Entry No"; Rec."Entry No") { ApplicationArea = All; }
            }
        }
    }
}

codeunit 50100 "GFN Nb Tests"
{
    Subtype = Test;

    local procedure ExpectEnd(var Row: Record "GFN Nb Row"; Expected: Text)
    var
        Url: Text;
    begin
        Url := GetUrl(ClientType::Web, 'My Company', ObjectType::Page, Page::"GFN Nb Rows", Row, true);
        if not Url.EndsWith(Expected) then
            Error('Unexpected URL: %1', Url);
    end;

    // A quote in the name of a field without a caption: main wrote it single.
    [Test]
    procedure QuoteInNameWithoutCaption()
    var
        Row: Record "GFN Nb Row";
    begin
        Row.SetRange("Owner's Note", 'x');
        ExpectEnd(Row, '&filter=%27Owner%27%27s%20Note%27%20IS%20%27x%27');
    end;

    // The current group 2 states without a measured cell: each is refused, as on main.
    [Test]
    procedure CurrentGroup2NoFilterRefused()
    var
        Row: Record "GFN Nb Row";
    begin
        Row.FilterGroup(2);
        ExpectEnd(Row, '&page=50100');
    end;

    [Test]
    procedure CurrentGroup2FilterInGroup0Refused()
    var
        Row: Record "GFN Nb Row";
    begin
        Row.SetRange("Entry No", 5);
        Row.FilterGroup(2);
        ExpectEnd(Row, '&page=50100');
    end;

    [Test]
    procedure CurrentGroup2FilterInGroup4Refused()
    var
        Row: Record "GFN Nb Row";
    begin
        Row.FilterGroup(4);
        Row.SetRange("Entry No", 5);
        Row.FilterGroup(2);
        ExpectEnd(Row, '&page=50100');
    end;

    [Test]
    procedure CurrentGroup2FiltersInGroups2And4Refused()
    var
        Row: Record "GFN Nb Row";
    begin
        Row.FilterGroup(4);
        Row.SetRange("Entry No", 5);
        Row.FilterGroup(2);
        Row.SetRange("Entry No", 1, 9);
        ExpectEnd(Row, '&filter=%27Entry%20No%27%20IS%20%271..9%27');
    end;

    [Test]
    procedure CurrentGroup2FiltersInGroups024Refused()
    var
        Row: Record "GFN Nb Row";
    begin
        Row.SetRange("Owner's Note", 'x');
        Row.FilterGroup(4);
        Row.SetRange("Entry No", 5);
        Row.FilterGroup(2);
        Row.SetRange("Entry No", 1, 9);
        ExpectEnd(Row, '&filter=%27Entry%20No%27%20IS%20%271..9%27');
    end;

    [Test]
    procedure CurrentGroup2SameFieldInGroups0And2Refused()
    var
        Row: Record "GFN Nb Row";
    begin
        Row.SetRange("Entry No", 5);
        Row.FilterGroup(2);
        Row.SetRange("Entry No", 1, 9);
        ExpectEnd(Row, '&filter=%27Entry%20No%27%20IS%20%271..9%27');
    end;

    // Current group 0 with filters in group 4 and another group: no cell, refused as on main.
    [Test]
    procedure CurrentGroup0FiltersInGroups0And4Refused()
    var
        Row: Record "GFN Nb Row";
    begin
        Row.FilterGroup(4);
        Row.SetRange("Entry No", 5);
        Row.FilterGroup(0);
        Row.SetRange("Owner's Note", 'x');
        ExpectEnd(Row, '&filter=%27Owner%27%27s%20Note%27%20IS%20%27x%27');
    end;

    [Test]
    procedure CurrentGroup0FiltersInGroups2And4Refused()
    var
        Row: Record "GFN Nb Row";
    begin
        Row.FilterGroup(4);
        Row.SetRange("Entry No", 5);
        Row.FilterGroup(2);
        Row.SetRange("Owner's Note", 'x');
        Row.FilterGroup(0);
        ExpectEnd(Row, '&page=50100');
    end;

    [Test]
    procedure CurrentGroup0FiltersInGroups024Refused()
    var
        Row: Record "GFN Nb Row";
    begin
        Row.FilterGroup(4);
        Row.SetRange("Entry No", 5);
        Row.FilterGroup(2);
        Row.SetRange("Entry No", 1, 9);
        Row.FilterGroup(0);
        Row.SetRange("Owner's Note", 'x');
        ExpectEnd(Row, '&filter=%27Owner%27%27s%20Note%27%20IS%20%27x%27');
    end;

    [Test]
    procedure FilterGroup1Refused()
    var
        Row: Record "GFN Nb Row";
    begin
        Row.FilterGroup(1);
        Row.SetRange("Entry No", 5);
        Row.FilterGroup(0);
        ExpectEnd(Row, '&page=50100');
    end;

    [Test]
    procedure CurrentGroup4Refused()
    var
        Row: Record "GFN Nb Row";
    begin
        Row.FilterGroup(4);
        Row.SetRange("Entry No", 5);
        ExpectEnd(Row, '&page=50100');
    end;

    [Test]
    procedure OptionFilterRefused()
    var
        Row: Record "GFN Nb Row";
    begin
        Row.SetRange(Choice, Row.Choice::Beta);
        ExpectEnd(Row, '');
    end;

    [Test]
    procedure HiddenOptionFilterRefused()
    var
        Row: Record "GFN Nb Row";
    begin
        Row.FilterGroup(2);
        Row.SetRange(Choice, Row.Choice::Beta);
        Row.FilterGroup(0);
        ExpectEnd(Row, '&page=50100');
    end;
}
