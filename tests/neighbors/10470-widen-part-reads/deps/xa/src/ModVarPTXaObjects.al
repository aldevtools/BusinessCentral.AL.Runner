// Cross-app fixture of the probe of al-runner issue 9956 (test: AL Language Coverage Tests app,
// pages/extensions/ModifyVariableControlPageTypes.al).
// - "XA ModVarPT ListPlus": a ListPlus page with a source table and controls bound to protected page variables, one of an
//   enum type with its own OnValidate, as page 99000887 "Work Center Load" of Base Application is; the dependent app extends
//   it with modify() blocks.
// - "XA ModVarPT Row", "XA ModVarPT Period" and "XA ModVarPT Log": the page's source table, the control's member list and the
//   log both apps' triggers write to (the dependent app's pages use them too).

table 77644 "XA ModVarPT Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { }
    }

    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

enum 77645 "XA ModVarPT Period"
{
    Extensible = false;

    value(0; Day) { Caption = 'Day'; }
    value(1; Week) { Caption = 'Week'; }
    value(2; Month) { Caption = 'Month'; }
}

codeunit 77646 "XA ModVarPT Log"
{
    SingleInstance = true;

    var
        Entries: Text;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    procedure Take(): Text
    var
        Result: Text;
    begin
        Result := Entries;
        Entries := '';
        exit(Result);
    end;
}

page 77647 "XA ModVarPT ListPlus"
{
    PageType = ListPlus;
    SourceTable = "XA ModVarPT Row";
    UsageCategory = None;
    Caption = 'XA ModVarPT ListPlus';

    layout
    {
        area(Content)
        {
            group(Options)
            {
                field(ViewBy; ViewBy)
                {
                    ApplicationArea = All;
                    Caption = 'View by';

                    trigger OnValidate()
                    begin
                        Log.Add('xa.ViewBy(' + Format(ViewBy) + ')');
                    end;
                }
                field(Note; NoteText)
                {
                    ApplicationArea = All;
                    Caption = 'Note';
                }
            }
        }
    }

    var
        Log: Codeunit "XA ModVarPT Log";

    protected var
        ViewBy: Enum "XA ModVarPT Period";
        NoteText: Text;
}
