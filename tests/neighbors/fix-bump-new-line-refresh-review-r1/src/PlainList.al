// A List over "LT FU Line" without a source filter, so a test filter alone decides whether the view has rows.
page 73686 "LT FU Plain List"
{
    PageType = List;
    SourceTable = "LT FU Line";
    AutoSplitKey = true;
    DelayedInsert = true;
    ApplicationArea = All;
    UsageCategory = None;

    layout
    {
        area(Content)
        {
            group(Header)
            {
                field(Boom; Boom)
                {
                    ApplicationArea = All;
                    Caption = 'Boom';

                    trigger OnValidate()
                    begin
                        Error('LT FU boom');
                    end;
                }
            }
            repeater(Lines)
            {
                field("Line No."; Rec."Line No.")
                {
                    ApplicationArea = All;
                }
                field("No."; Rec."No.")
                {
                    ApplicationArea = All;
                }
            }
        }
    }

    var
        Boom: Integer;
}
