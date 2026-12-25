// Every link that takes a value out of an AllObjWithCaption row without an AL read of the field: the value is a filter.
report 50921 "NCS Link Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Obj; AllObjWithCaption)
        {
            DataItemTableView = where("Object Type" = const(Table), "Object Name" = const('NCS Cds Thing'));

            dataitem(Driver; "NCS Driver")
            {
                DataItemLink = "Subtype Text" = field("Object Subtype");

                trigger OnAfterGetRecord()
                begin
                    Found += 1;
                end;
            }
        }
    }

    trigger OnPostReport()
    begin
        if Found <> 1 then
            Error('found %1', Found);
    end;

    var
        Found: Integer;
}

report 50922 "NCS Id Link Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    dataset
    {
        dataitem(Obj; AllObjWithCaption)
        {
            DataItemTableView = where("Object Type" = const(Table), "Object Name" = const('NCS Cds Thing'));

            dataitem(Driver; "NCS Driver")
            {
                DataItemLink = "Table ID" = field("Object ID");

                trigger OnAfterGetRecord()
                begin
                    Found += 1;
                end;
            }
        }
    }

    trigger OnPostReport()
    begin
        if Found <> 1 then
            Error('found %1', Found);
    end;

    var
        Found: Integer;
}

page 50922 "NCS Driver List"
{
    PageType = ListPart;
    SourceTable = "NCS Driver";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(No; Rec."No.") { }
            }
        }
    }
}

page 50927 "NCS Driver Run List"
{
    PageType = List;
    SourceTable = "NCS Driver";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(No; Rec."No.") { }
            }
        }
    }
}

page 50923 "NCS Part Host Field"
{
    PageType = Card;
    SourceTable = AllObjWithCaption;
    SourceTableView = where("Object Type" = const(Table), "Object Name" = const('NCS Cds Thing'));

    layout
    {
        area(Content)
        {
            field(ObjCaption; Rec."Object Caption") { }
            part(Lines; "NCS Driver List")
            {
                SubPageLink = "Subtype Text" = field("Object Subtype");
            }
        }
    }
}

page 50924 "NCS Part Host Filter"
{
    PageType = Card;
    SourceTable = AllObjWithCaption;
    SourceTableView = where("Object Type" = const(Table), "Object Name" = const('NCS Cds Thing'));

    layout
    {
        area(Content)
        {
            field(ObjCaption; Rec."Object Caption") { }
            part(Lines; "NCS Driver List")
            {
                SubPageLink = "Subtype Text" = field(filter("Object Subtype"));
            }
        }
    }
}

page 50925 "NCS Part Host Id"
{
    PageType = Card;
    SourceTable = AllObjWithCaption;
    SourceTableView = where("Object Type" = const(Table), "Object Name" = const('NCS Cds Thing'));

    layout
    {
        area(Content)
        {
            field(ObjCaption; Rec."Object Caption") { }
            part(Lines; "NCS Driver List")
            {
                SubPageLink = "Table ID" = field("Object ID");
            }
        }
    }

    actions
    {
        area(Processing)
        {
            action(RunByField)
            {
                RunObject = page "NCS Driver Run List";
                RunPageLink = "Subtype Text" = field("Object Subtype");
            }
            action(RunByFilter)
            {
                RunObject = page "NCS Driver Run List";
                RunPageLink = "Subtype Text" = field(filter("Object Subtype"));
            }
            action(RunById)
            {
                RunObject = page "NCS Driver Run List";
                RunPageLink = "Table ID" = field("Object ID");
            }
        }
    }
}

xmlport 50920 "NCS Link Port"
{
    Direction = Export;
    Format = Xml;

    schema
    {
        textelement(Root)
        {
            tableelement(Obj; AllObjWithCaption)
            {
                SourceTableView = where("Object Type" = const(Table), "Object Name" = const('NCS Cds Thing'));

                tableelement(Driver; "NCS Driver")
                {
                    LinkTable = Obj;
                    LinkFields = "Subtype Text" = field("Object Subtype");

                    fieldelement(No; Driver."No.") { }
                }
            }
        }
    }
}

table 50924 "NCS Link Buffer"
{
    fields
    {
        field(1; "No."; Integer) { }
        field(2; Content; Blob) { }
    }

    keys { key(PK; "No.") { Clustered = true; } }
}

page 50926 "NCS Pick Page"
{
    PageType = Card;
    SourceTable = "NCS Driver";

    layout
    {
        area(Content)
        {
            field(Picked; Rec."Subtype Code")
            {
                TableRelation = AllObjWithCaption."Object Subtype";
                LookupPageId = "NCS Subtype Page";
            }
        }
    }
}
