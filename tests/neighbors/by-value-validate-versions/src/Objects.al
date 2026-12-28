table 59070 "NB Attr"
{
    fields
    {
        field(1; ID; Integer) { }
        field(2; Name; Text[100])
        {
            trigger OnValidate()
            begin
                Check(Rec);
            end;
        }
    }
    keys
    {
        key(PK; ID) { Clustered = true; }
        key(ByName; Name) { }
    }

    local procedure Check(Row: Record "NB Attr")
    begin
        if (Row.GetFilters() <> '') or (Row.FilterGroup() <> 0) or (Row.Count() <> 2) then
            Error('copy: filters=%1 group=%2 count=%3', Row.GetFilters(), Row.FilterGroup(), Row.Count());
    end;
}

codeunit 59071 "NB Helper"
{
    procedure Seed()
    var
        Attr: Record "NB Attr";
    begin
        Attr.DeleteAll();
        Attr.ID := 1;
        Attr.Name := 'one';
        Attr.Insert();
        Attr.ID := 2;
        Attr.Name := 'two';
        Attr.Insert();
        Commit();
    end;

    procedure ValidateFiltered()
    var
        Attr: Record "NB Attr";
    begin
        Attr.FilterGroup(2);
        Attr.SetFilter(ID, '>%1', 0);
        Attr.FilterGroup(0);
        Attr.SetRange(Name, 'new');
        if Attr.FindFirst() then
            Error('seed');
        Attr.Init();
        Attr.Validate(Name, 'new');
    end;
}

report 59072 "NB No Item"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    dataset { }

    var
        Trigger_: Integer;

    procedure Use(NewTrigger: Integer)
    begin
        Trigger_ := NewTrigger;
    end;

    trigger OnPreReport()
    var
        Helper: Codeunit "NB Helper";
    begin
        if Trigger_ = 1 then
            Helper.ValidateFiltered();
        if Trigger_ = 2 then
            Local();
    end;

    trigger OnPostReport()
    begin
        if Trigger_ = 3 then
            Local();
    end;

    local procedure Local()
    var
        Attr: Record "NB Attr";
    begin
        Attr.SetRange(Name, 'new');
        if not Attr.FindFirst() then begin
            Attr.Init();
            Attr.Validate(Name, 'new');
        end;
    end;
}

report 59073 "NB Init Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    dataset { }

    trigger OnInitReport()
    var
        Attr: Record "NB Attr";
    begin
        Attr.SetRange(Name, 'new');
        if not Attr.FindFirst() then begin
            Attr.Init();
            Attr.Validate(Name, 'new');
        end;
    end;
}

report 59074 "NB Two Items"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(First; "NB Attr")
        {
            DataItemTableView = sorting(ID) where(ID = const(1));

            trigger OnAfterGetRecord()
            begin
                if Trigger_ = 1 then
                    Local();
            end;
        }
        dataitem(Second; "NB Attr")
        {
            DataItemTableView = sorting(ID) where(ID = const(2));

            trigger OnAfterGetRecord()
            begin
                if Trigger_ = 2 then
                    Local();
            end;
        }
    }

    var
        Trigger_: Integer;

    procedure Use(NewTrigger: Integer)
    begin
        Trigger_ := NewTrigger;
    end;

    local procedure Local()
    var
        Attr: Record "NB Attr";
    begin
        Attr.SetRange(Name, 'new');
        if not Attr.FindFirst() then begin
            Attr.Init();
            Attr.Validate(Name, 'new');
        end;
    end;
}

report 59075 "NB Nested Items"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Outer; "NB Attr")
        {
            DataItemTableView = sorting(ID) where(ID = const(1));

            dataitem(Inner; "NB Attr")
            {
                DataItemTableView = sorting(ID) where(ID = const(2));

                trigger OnAfterGetRecord()
                var
                    Helper: Codeunit "NB Helper";
                begin
                    Helper.ValidateFiltered();
                end;
            }
        }
    }
}

report 59076 "NB Extended"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    dataset { }

    trigger OnPreReport()
    var
        Helper: Codeunit "NB Helper";
    begin
        Helper.ValidateFiltered();
    end;
}

reportextension 59077 "NB Extension" extends "NB Extended"
{
}

report 59078 "NB Request"
{
    ProcessingOnly = true;
    dataset { }

    requestpage
    {
        trigger OnOpenPage()
        var
            Attr: Record "NB Attr";
        begin
            Attr.SetRange(Name, 'new');
            if not Attr.FindFirst() then begin
                Attr.Init();
                Attr.Validate(Name, 'new');
            end;
        end;
    }
}

report 59080 "NB Extension Code"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    dataset { }
}

reportextension 59081 "NB Code Extension" extends "NB Extension Code"
{
    trigger OnPreReport()
    var
        Helper: Codeunit "NB Helper";
    begin
        Helper.ValidateFiltered();
    end;
}
