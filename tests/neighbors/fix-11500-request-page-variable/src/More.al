report 50103 R4
{
    ProcessingOnly = true;
    requestpage
    {
        layout
        {
            area(Content)
            {
                field(T; RpText) { ApplicationArea = All; }
                field(I; RpInt) { ApplicationArea = All; }
                field(O; RpOpt) { ApplicationArea = All; }
                field(Arr; RpArr[2]) { ApplicationArea = All; }
                field(V; RpInt) { ApplicationArea = All; Visible = RpFlag; Enabled = RpInt > 0; }
                field(C; RpCode) { ApplicationArea = All; Editable = RpFlag; }
            }
        }
        var
            RpText: Text;
            RpInt: Integer;
            RpOpt: Option A,B,C;
            RpArr: array[3] of Decimal;
            RpCode: Code[10];
            RpFlag: Boolean;

        trigger OnOpenPage()
        begin
            RpFlag := true;
            RpInt := 3;
        end;
    }
}
report 50104 R5
{
    ProcessingOnly = true;
    requestpage { layout { area(Content) { } } }
}
reportextension 50101 E5 extends R5
{
    requestpage
    {
        layout { addfirst(Content) { field(X; ExtRp) { ApplicationArea = All; } } }
        var
            ExtRp: Integer;
    }
}
