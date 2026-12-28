// One report per source of the validated record's row, and per request page trigger. Values: corpus PR 2962, the BVX_ tests.
report 59082 "NB Item Plain"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Item; "NB Attr")
        {
            trigger OnAfterGetRecord()
            begin
                Item.Validate(Name, 'new');
            end;
        }
    }
}

report 59083 "NB Item Linked"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Upper; "NB Attr")
        {
            dataitem(Lower; "NB Attr")
            {
                DataItemLink = ID = field(ID);

                trigger OnAfterGetRecord()
                begin
                    Lower.Validate(Name, 'new');
                end;
            }
        }
    }
}

report 59084 "NB Item Filtered"
{
    ProcessingOnly = true;

    dataset
    {
        dataitem(Item; "NB Attr")
        {
            trigger OnAfterGetRecord()
            begin
                Item.Validate(Name, 'new');
            end;
        }
    }
}

report 59085 "NB Item Temporary"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Item; "NB Attr")
        {
            UseTemporary = true;

            trigger OnPreDataItem()
            begin
                Item.ID := 7;
                Item.Name := 'temp';
                Item.Insert();
            end;

            trigger OnAfterGetRecord()
            begin
                Item.Validate(Name, 'new');
            end;
        }
    }
}

report 59086 "NB Item Sorted"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Item; "NB Attr")
        {
            DataItemTableView = sorting(Name) order(descending);

            trigger OnAfterGetRecord()
            begin
                Item.Validate(Name, 'new');
            end;
        }
    }
}

report 59087 "NB Item PreDataItem"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Item; "NB Attr")
        {
            trigger OnPreDataItem()
            begin
                Item.Validate(Name, 'new');
            end;
        }
    }
}

report 59088 "NB Item No Row"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Item; "NB Attr")
        {
            trigger OnPostDataItem()
            begin
                Item.Validate(Name, 'new');
            end;
        }
    }
}

report 59089 "NB Item Where"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Item; "NB Attr")
        {
            DataItemTableView = sorting(ID) where(ID = filter(> 1));

            trigger OnAfterGetRecord()
            begin
                Item.Validate(Name, 'new');
            end;
        }
    }
}

report 59090 "NB Upper Where"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Upper; "NB Attr")
        {
            DataItemTableView = sorting(ID) where(ID = const(2));

            dataitem(Lower; "NB Attr")
            {
                DataItemLink = ID = field(ID);
            }

            trigger OnPostDataItem()
            begin
                Upper.Validate(Name, 'new');
            end;
        }
    }
}

report 59091 "NB Request OnInit"
{
    ProcessingOnly = true;
    dataset { }

    requestpage
    {
        trigger OnInit()
        var
            Attr: Record "NB Attr";
        begin
            Attr.SetRange(Name, 'new');
            Attr.Init();
            Attr.Validate(Name, 'new');
        end;
    }
}

report 59092 "NB Request Triggers"
{
    ProcessingOnly = true;
    dataset { }

    requestpage
    {
        layout
        {
            area(content)
            {
                field(EntryCtl; Entry)
                {
                    trigger OnValidate()
                    begin
                        if Way = 1 then
                            Local();
                    end;
                }
            }
        }

        trigger OnClosePage()
        begin
            if Way = 2 then
                Local();
        end;

        trigger OnQueryClosePage(CloseAction: Action): Boolean
        begin
            if Way = 3 then
                Local();
            exit(true);
        end;
    }

    var
        Way: Integer;
        Entry: Integer;

    procedure Use(NewWay: Integer)
    begin
        Way := NewWay;
    end;

    local procedure Local()
    var
        Attr: Record "NB Attr";
    begin
        Attr.SetRange(Name, 'new');
        Attr.Init();
        Attr.Validate(Name, 'new');
    end;
}

report 59093 "NB Request Source"
{
    ProcessingOnly = true;
    dataset { }

    requestpage
    {
        SourceTable = "NB Attr";

        layout
        {
            area(content)
            {
                field(EntryCtl; Entry)
                {
                    trigger OnValidate()
                    begin
                        if Way = 2 then
                            Rec.Validate(Name, 'new');
                        if Way = 3 then
                            Local();
                    end;
                }
            }
        }

        trigger OnOpenPage()
        begin
            if Way = 1 then
                Rec.Validate(Name, 'new');
        end;

        trigger OnAfterGetRecord()
        begin
            if Way = 4 then
                Rec.Validate(Name, 'new');
            if Way = 5 then
                Local();
        end;

        trigger OnAfterGetCurrRecord()
        begin
            if Way = 6 then
                Local();
        end;
    }

    var
        Way: Integer;
        Entry: Integer;

    procedure Use(NewWay: Integer)
    begin
        Way := NewWay;
    end;

    local procedure Local()
    var
        Attr: Record "NB Attr";
    begin
        Attr.SetRange(Name, 'new');
        Attr.Init();
        Attr.Validate(Name, 'new');
    end;
}

report 59094 "NB Request Temp Source"
{
    ProcessingOnly = true;
    dataset { }

    requestpage
    {
        SourceTable = "NB Attr";
        SourceTableTemporary = true;

        trigger OnOpenPage()
        begin
            Rec.ID := 11;
            Rec.Name := 'temp';
            Rec.Insert();
            Rec.FindFirst();
            Rec.Validate(Name, 'new');
        end;
    }
}
