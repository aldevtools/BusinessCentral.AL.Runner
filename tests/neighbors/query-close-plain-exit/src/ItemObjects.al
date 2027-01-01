// A report whose code sets the view of a data item before or during the run.
report 61040 "QPI Items"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(First; "QPR Row")
        {
            trigger OnPreDataItem()
            begin
                State.Log('first ' + First.GetView(false));
            end;

            trigger OnAfterGetRecord()
            begin
                if State.Form() = 'item' then
                    Second.SetRange(Id, 2);
            end;
        }
        dataitem(Second; "QPR Row")
        {
            trigger OnPreDataItem()
            begin
                State.Log('second ' + Second.GetView(false));
            end;
        }
    }

    trigger OnInitReport()
    begin
        if State.Form() = 'init' then
            Change(true);
    end;

    procedure Change(WithKey: Boolean)
    begin
        if WithKey then
            First.SetCurrentKey(Name);
        First.SetRange(Id, 2);
    end;

    var
        State: Codeunit "QPE State";
}
