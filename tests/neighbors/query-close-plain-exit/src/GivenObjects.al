// A report started with parameters, whose code or SetTableView set the view of a data item before.
report 61041 "QPG Items"
{
    ProcessingOnly = true;

    dataset
    {
        dataitem(First; "QPR Row")
        {
            RequestFilterFields = Id;

            trigger OnPreDataItem()
            begin
                State.Log('first ' + First.GetView(false));
            end;
        }
        dataitem(Second; "QPR Row")
        {
            RequestFilterFields = Id;

            trigger OnPreDataItem()
            begin
                State.Log('second ' + Second.GetView(false));
            end;
        }
    }

    requestpage
    {
        layout
        {
            area(Content)
            {
                field(NoteCtl; Note) { ApplicationArea = All; }
            }
        }

        trigger OnQueryClosePage(CloseAction: Action): Boolean
        begin
            exit(State.Form() <> 'leave');
        end;
    }

    procedure Change()
    begin
        First.SetRange(Id, 2);
    end;

    var
        Note: Text;
        State: Codeunit "QPE State";
}
