enum 77160 "NB RB Kind"
{
    Extensible = true;

    value(0; " ") { Caption = ' '; }
    value(1; First) { }
    value(2; Second) { Caption = 'Other'; }
}

table 77161 "NB RB Setup"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Choice; Enum "NB RB Kind") { }
        field(3; Checked; Enum "NB RB Kind")
        {
            trigger OnValidate()
            begin
            end;
        }
    }

    keys { key(PK; Id) { } }
}

codeunit 77162 "NB RB Log"
{
    SingleInstance = true;

    var
        M: Integer;
        Seen: Text;

    procedure SetMode(N: Integer)
    begin
        M := N;
        Seen := '';
    end;

    procedure Mode(): Integer
    begin
        exit(M);
    end;

    procedure Note(T: Text)
    begin
        Seen += T + ';';
    end;

    procedure Noted(): Text
    begin
        exit(Seen);
    end;
}

report 77163 "NB RB Report"
{
    ProcessingOnly = true;
    dataset
    {
        dataitem(Item; "NB RB Setup")
        {
        }
    }

    requestpage
    {
        layout
        {
            area(Content)
            {
                field(NoGroup; Setup.Choice)
                {
                    ApplicationArea = All;
                    trigger OnValidate() begin end;
                }
                group(Grp)
                {
                    field(FieldCtl; Setup.Choice)
                    {
                        ApplicationArea = All;
                        trigger OnValidate()
                        begin
                            Log.Note('field ' + Format(Setup.Choice.AsInteger()));
                        end;
                    }
                    field(ElemCtl; Arr[2])
                    {
                        ApplicationArea = All;
                        trigger OnValidate()
                        begin
                            Log.Note('element ' + Format(Arr[2].AsInteger()));
                        end;
                    }
                    field(SectionCtl; SectionVar)
                    {
                        ApplicationArea = All;
                        trigger OnValidate()
                        begin
                            Log.Note('section ' + Format(SectionVar.AsInteger()));
                        end;
                    }
                    field(NoValidate; Setup.Choice) { ApplicationArea = All; }
                    field(ExtraProperty; Setup.Choice)
                    {
                        ApplicationArea = All;
                        Caption = 'Extra';
                        trigger OnValidate() begin end;
                    }
                    field(TableValidate; Setup.Checked)
                    {
                        ApplicationArea = All;
                        trigger OnValidate() begin end;
                    }
                    field(TempCtl; TempSetup.Choice)
                    {
                        ApplicationArea = All;
                        trigger OnValidate() begin end;
                    }
                    field(ItemCtl; Item.Choice)
                    {
                        ApplicationArea = All;
                        trigger OnValidate() begin end;
                    }
                }
            }
        }

        var
            SectionVar: Enum "NB RB Kind";
    }

    var
        Setup: Record "NB RB Setup";
        TempSetup: Record "NB RB Setup" temporary;
        Log: Codeunit "NB RB Log";
        Arr: array[2] of Enum "NB RB Kind";

    trigger OnPreReport()
    begin
        Log.Note('report ' + Format(Setup.Choice.AsInteger()) + ' ' + Format(Arr[2].AsInteger()));
    end;
}

report 77164 "NB RB Saved"
{
    ProcessingOnly = true;

    requestpage
    {
        SaveValues = true;

        layout
        {
            area(Content)
            {
                group(Grp)
                {
                    field(FieldCtl; Setup.Choice)
                    {
                        ApplicationArea = All;
                        trigger OnValidate() begin end;
                    }
                    field(SectionCtl; SectionVar)
                    {
                        ApplicationArea = All;
                        trigger OnValidate() begin end;
                    }
                }
            }
        }

        var
            SectionVar: Enum "NB RB Kind";
    }

    var
        Setup: Record "NB RB Setup";
}

report 77165 "NB RB Integer"
{
    ProcessingOnly = true;

    requestpage
    {
        layout
        {
            area(Content)
            {
                group(Grp)
                {
                    field(NumberCtl; Number)
                    {
                        ApplicationArea = All;
                        trigger OnValidate() begin end;
                    }
                }
            }
        }

        var
            Number: Integer;
    }
}

report 77169 "NB RB No Validate"
{
    ProcessingOnly = true;

    requestpage
    {
        layout
        {
            area(Content)
            {
                group(Grp)
                {
                    field(SectionCtl; SectionVar) { ApplicationArea = All; }
                }
            }
        }

        var
            SectionVar: Enum "NB RB Kind";
    }
}

page 77167 "NB RB Page"
{
    layout
    {
        area(Content)
        {
            group(Grp)
            {
                field(VarCtl; Choice)
                {
                    ApplicationArea = All;
                    trigger OnValidate() begin end;
                }
            }
        }
    }

    var
        Choice: Enum "NB RB Kind";
}
