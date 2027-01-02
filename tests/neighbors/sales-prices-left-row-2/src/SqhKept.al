// local object: probe shape of its own (an OnInit SetFilter that OnAfterGetCurrRecord takes away again)
page 50988 "NB SQH List"
{
    PageType = List;
    SourceTable = "NB SQF Row";
    ApplicationArea = All;
    UsageCategory = None;
    DelayedInsert = true;

    layout
    {
        area(Content)
        {
            group(General)
            {
                field(Measured; Measured)
                {
                    ApplicationArea = All;

                    trigger OnValidate()
                    begin
                        CurrPage.SaveRecord();
                        Rec.SetFilter(Tag, Measured);
                        CurrPage.Update(false);
                    end;
                }
            }
            repeater(Control1)
            {
                field(Tag; Rec.Tag) { ApplicationArea = All; }
                field("No."; Rec."No.") { ApplicationArea = All; }
                field(Grp; Rec.Grp) { ApplicationArea = All; }
            }
        }
    }

    trigger OnInit()
    begin
        Rec.SetFilter(Grp, 'S');
    end;

    trigger OnAfterGetCurrRecord()
    begin
        if not Cleared then begin
            Cleared := true;
            Rec.SetRange(Grp);
        end;
    end;

    var
        Cleared: Boolean;
        Measured: Code[50];
}

codeunit 50988 "NB SQH Kept Filter Tests"
{
    Subtype = Test;

    // Main answers this SetValue, so the page must not be refused. The test open drops the OnInit filter
    // (assumption page-open-drops-oninit-view), so the SetRange above has nothing left to take away.
    [Test]
    procedure SQ_H_KeptFilterTakenAway()
    var
        Log: Codeunit "NB SQF Log";
        P: TestPage "NB SQH List";
    begin
        Log.Seed(0, 'A');
        P.OpenEdit();
        P.Measured.SetValue('C');
        if P.Tag.Value() <> 'C' then
            Error('at %1', P.Tag.Value());
        P.Close();
    end;
}
