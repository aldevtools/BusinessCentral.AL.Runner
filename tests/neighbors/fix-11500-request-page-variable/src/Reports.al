report 50100 R1
{
    ProcessingOnly = true;
    requestpage
    {
        layout { area(Content) { field(A; ScheduleTask) { ApplicationArea = All; } } }
    }
    var
        [InDataSet]
        ScheduleTask: Boolean;
}
report 50101 R2
{
    ProcessingOnly = true;
    requestpage
    {
        layout { area(Content) { field(A; ScheduleTask) { ApplicationArea = All; } } }
        var
            ScheduleTask: Boolean;
    }
}
report 50102 R3
{
    ProcessingOnly = true;
    requestpage
    {
        layout { area(Content) { field(A; ScheduleTask) { ApplicationArea = All; } } }
    }
    protected var
        ScheduleTask: Boolean;
}
reportextension 50100 E3 extends R3
{
    requestpage
    {
        layout
        {
            addlast(Content)
            {
                field(B; ScheduleTask) { ApplicationArea = All; }
                field(C; ExtTask) { ApplicationArea = All; }
            }
        }
    }
    var
        ExtTask: Boolean;
}
