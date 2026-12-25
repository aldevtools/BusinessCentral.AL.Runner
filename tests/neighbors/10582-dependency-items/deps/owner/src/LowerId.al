// Two report extensions that share no data item; the one of the app that depends on this one has the lower object id.
report 50821 "NB Two Items"
{
    dataset
    {
        dataitem(ItemOne; "NB Row")
        {
            DataItemTableView = where(Kind = const('ROOT'));
            column(OneNo; "No.") { }
        }
        dataitem(ItemTwo; "NB Row")
        {
            DataItemTableView = where(Kind = const('NEST'));
            column(TwoNo; "No.") { }
        }
    }
}

reportextension 50895 "NB Two Items Owner" extends "NB Two Items"
{
    dataset
    {
        add(ItemOne) { column(ColA; "No." + 41) { } }
        modify(ItemOne)
        {
            trigger OnAfterAfterGetRecord() begin Trace.Push('own'); end;
        }
    }

    var
        Trace: Codeunit "NB Trace";
}

report 50822 "NB Two Fields"
{
    dataset
    {
        dataitem(ItemOne; "NB Row")
        {
            DataItemTableView = where(Kind = const('ROOT'));
            column(OneNo; "No.") { }
        }
        dataitem(ItemTwo; "NB Row")
        {
            DataItemTableView = where(Kind = const('NEST'));
            column(TwoNo; "No.") { }
        }
    }

    requestpage
    {
        layout { area(Content) { } }
    }
}

reportextension 50896 "NB Two Fields Owner" extends "NB Two Fields"
{
    dataset
    {
        add(ItemOne) { column(ColA; "No." + 41) { } }
        modify(ItemOne)
        {
            trigger OnAfterAfterGetRecord() begin Trace.Push('own'); end;
        }
    }

    requestpage
    {
        layout { addlast(Content) { field(FieldA; FieldA) { } } }
    }

    var
        Trace: Codeunit "NB Trace";
        FieldA: Integer;
}
