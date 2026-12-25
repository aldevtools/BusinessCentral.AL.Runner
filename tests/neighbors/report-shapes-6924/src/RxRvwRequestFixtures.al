report 97263 "RX Rvw RQ Validate"
{
    UsageCategory = None;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwReq01.docx';

    dataset
    {
        dataitem(Head; "RX Rvw Row")
        {
            column(HeadCol; Id) { }
            dataitem(Line; "RX Rvw Kid")
            {
                DataItemLink = Ref = field(Id);
                column(A1; Id) { }
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
            }
        }
    }

    requestpage
    {
        layout
        {
            area(Content)
            {
                field(Shown; Shown)
                {
                    ApplicationArea = All;
                    Caption = 'Shown';

                    trigger OnValidate()
                    begin
                        Error('OnValidate ran');
                    end;
                }
            }
        }
    }

    var
        Shown: Boolean;
}

report 97264 "RX Rvw RQ Lookup"
{
    UsageCategory = None;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwReq02.docx';

    dataset
    {
        dataitem(Head; "RX Rvw Row")
        {
            column(HeadCol; Id) { }
            dataitem(Line; "RX Rvw Kid")
            {
                DataItemLink = Ref = field(Id);
                column(A1; Id) { }
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
            }
        }
    }

    requestpage
    {
        layout
        {
            area(Content)
            {
                field(Shown; Shown)
                {
                    ApplicationArea = All;
                    Caption = 'Shown';

                    trigger OnLookup(var Text: Text): Boolean
                    begin
                        Error('OnLookup ran');
                    end;
                }
            }
        }
    }

    var
        Shown: Boolean;
}

report 97265 "RX Rvw RQ AssistEdit"
{
    UsageCategory = None;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwReq03.docx';

    dataset
    {
        dataitem(Head; "RX Rvw Row")
        {
            column(HeadCol; Id) { }
            dataitem(Line; "RX Rvw Kid")
            {
                DataItemLink = Ref = field(Id);
                column(A1; Id) { }
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
            }
        }
    }

    requestpage
    {
        layout
        {
            area(Content)
            {
                field(Shown; Shown)
                {
                    ApplicationArea = All;
                    Caption = 'Shown';

                    trigger OnAssistEdit()
                    begin
                        Error('OnAssistEdit ran');
                    end;
                }
            }
        }
    }

    var
        Shown: Boolean;
}

report 97266 "RX Rvw RQ DrillDown"
{
    UsageCategory = None;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwReq04.docx';

    dataset
    {
        dataitem(Head; "RX Rvw Row")
        {
            column(HeadCol; Id) { }
            dataitem(Line; "RX Rvw Kid")
            {
                DataItemLink = Ref = field(Id);
                column(A1; Id) { }
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
            }
        }
    }

    requestpage
    {
        layout
        {
            area(Content)
            {
                field(Shown; Shown)
                {
                    ApplicationArea = All;
                    Caption = 'Shown';

                    trigger OnDrillDown()
                    begin
                        Error('OnDrillDown ran');
                    end;
                }
            }
        }
    }

    var
        Shown: Boolean;
}

report 97267 "RX Rvw RQ Action"
{
    UsageCategory = None;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwReq05.docx';

    dataset
    {
        dataitem(Head; "RX Rvw Row")
        {
            column(HeadCol; Id) { }
            dataitem(Line; "RX Rvw Kid")
            {
                DataItemLink = Ref = field(Id);
                column(A1; Id) { }
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
            }
        }
    }

    requestpage
    {
        actions
        {
            area(Processing)
            {
                action(Probe)
                {
                    ApplicationArea = All;
                    Caption = 'Probe';

                    trigger OnAction()
                    begin
                        Error('OnAction ran');
                    end;
                }
            }
        }
    }

    var
        Shown: Boolean;
}

report 97268 "RX Rvw RQ Source"
{
    UsageCategory = None;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwReq06.docx';

    dataset
    {
        dataitem(Head; "RX Rvw Row")
        {
            column(HeadCol; Id) { }
            dataitem(Line; "RX Rvw Kid")
            {
                DataItemLink = Ref = field(Id);
                column(A1; Id) { }
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
            }
        }
    }

    requestpage
    {
        SourceTable = "RX Rvw Row";

        trigger OnOpenPage()
        begin
            Shown := true;
        end;
    }

    var
        Shown: Boolean;
}

report 97269 "RX Rvw RQ SourceOnly"
{
    UsageCategory = None;
    DefaultLayout = Word;
    WordLayout = './reports/html-email-body/RxRvwReq07.docx';

    dataset
    {
        dataitem(Head; "RX Rvw Row")
        {
            column(HeadCol; Id) { }
            dataitem(Line; "RX Rvw Kid")
            {
                DataItemLink = Ref = field(Id);
                column(A1; Id) { }
            }
            dataitem(Note; Integer)
            {
                DataItemTableView = sorting(Number) where(Number = const(1));
                column(NoteCol; Number) { }
            }
        }
    }

    requestpage
    {
        SourceTable = "RX Rvw Row";
    }

    var
        Shown: Boolean;
}

