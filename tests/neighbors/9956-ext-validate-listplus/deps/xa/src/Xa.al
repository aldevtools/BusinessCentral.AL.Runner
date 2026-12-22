// The base app of the cross-app cell: a ListPlus page with a source table and a control bound to a protected page variable
// of an enum type with its own OnValidate (the shape of page 99000887 "Work Center Load"); the neighbor app extends it.
table 50900 "N9956 Row"
{
    fields { field(1; "No."; Code[20]) { } }
    keys { key(PK; "No.") { Clustered = true; } }
}

enum 50901 "N9956 Period"
{
    value(0; Day) { Caption = 'Day'; }
    value(1; Week) { Caption = 'Week'; }
    value(2; Month) { Caption = 'Month'; }
}

codeunit 50902 "N9956 Log"
{
    SingleInstance = true;
    var Entries: Text;
    procedure Add(Entry: Text) begin Entries += Entry + ';'; end;
    procedure Take(): Text var R: Text; begin R := Entries; Entries := ''; exit(R); end;
    procedure Expect(Expected: Text)
    var Actual: Text;
    begin
        Actual := Take();
        if Actual <> Expected then
            Error('Expected the log %1, got %2', Expected, Actual);
    end;
}

page 50903 "N9956 XA ListPlus"
{
    PageType = ListPlus;
    SourceTable = "N9956 Row";
    layout
    {
        area(Content)
        {
            group(Options)
            {
                field(ViewBy; ViewBy) { trigger OnValidate() begin Log.Add('xa.ViewBy(' + Format(ViewBy) + ')'); end; }
            }
        }
    }
    var Log: Codeunit "N9956 Log";
    protected var ViewBy: Enum "N9956 Period";
}

// A ListPlus page that two other apps extend (the dependency XB and the neighbor app).
page 50904 "N9956 XA ListPlus Two"
{
    PageType = ListPlus;
    SourceTable = "N9956 Row";
    layout
    {
        area(Content)
        {
            group(Options)
            {
                field(ViewBy; ViewBy) { trigger OnValidate() begin Log.Add('xa.ViewBy(' + Format(ViewBy) + ')'); end; }
            }
        }
    }
    var Log: Codeunit "N9956 Log";
    protected var ViewBy: Enum "N9956 Period";
}
