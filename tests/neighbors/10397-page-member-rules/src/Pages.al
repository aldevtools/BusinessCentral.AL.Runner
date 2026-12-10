table 50100 "NB Row"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

// Each layout member with properties of its own list: no AL0124.
page 50101 "NB Owner Properties"
{
    PageType = Card;
    SourceTable = "NB Row";

    layout
    {
        area(Content)
        {
            group(General)
            {
                Caption = 'General';
                Visible = true;
                field(Name; Rec.Name)
                {
                    Caption = 'Name';
                    ApplicationArea = All;
                    ToolTip = 'The name.';
                }
            }
            part(Rows; "NB Rows Part")
            {
                Caption = 'Rows';
                ApplicationArea = All;
                SubPageLink = Id = field(Id);
            }
        }
        area(FactBoxes)
        {
            systempart(Notes; Notes)
            {
                ApplicationArea = All;
            }
        }
    }
}

page 50102 "NB Rows Part"
{
    PageType = ListPart;
    SourceTable = "NB Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                Editable = false;
                field(Id; Rec.Id) { ApplicationArea = All; }
            }
        }
    }
}

page 50103 "NB Cue Part"
{
    PageType = CardPart;
    SourceTable = "NB Row";

    layout
    {
        area(Content)
        {
            cuegroup(Cues)
            {
                Caption = 'Cues';
                field(Id; Rec.Id) { ApplicationArea = All; }
            }
        }
    }
}

// A List page's views: filters only, and a layout with SharedLayout = false in any case.
page 50104 "NB Views List"
{
    PageType = List;
    SourceTable = "NB Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { }
                field(Name; Rec.Name) { }
            }
        }
    }

    views
    {
        view(FiltersOnly)
        {
            Filters = where(Id = const(1));
        }
        view(SharedLayoutFalse)
        {
            SharedLayout = false;
            layout
            {
                modify(Name) { Visible = false; }
            }
        }
        view(SharedLayoutUpperCase)
        {
            sharedlayout = FALSE;
            layout
            {
                movefirst(Rows; Name)
            }
        }
    }
}

page 50105 "NB Lower Case List"
{
    PageType = list;
    SourceTable = "NB Row";

    layout
    {
        area(Content)
        {
            repeater(Rows)
            {
                field(Id; Rec.Id) { }
            }
        }
    }

    views
    {
        view(One)
        {
            Filters = where(Id = const(1));
        }
    }
}

page 50106 "NB Empty Views Card"
{
    PageType = Card;
    SourceTable = "NB Row";

    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { }
        }
    }

    views
    {
    }
}

pageextension 50107 "NB Empty Views Ext" extends "NB Empty Views Card"
{
    views
    {
    }
}

pageextension 50108 "NB Added View Ext" extends "NB Views List"
{
    views
    {
        addlast
        {
            view(Added)
            {
                Filters = where(Id = const(2));
            }
        }
    }
}

// The other members with properties of their own list, and Description on the area: no AL0124.
page 50109 "NB Other Members"
{
    PageType = Card;
    SourceTable = "NB Row";

    layout
    {
        area(Content)
        {
            Description = 'Content';
            fixed(Totals)
            {
                Caption = 'Totals';
                group(TotalsGroup)
                {
                    field(Id; Rec.Id) { }
                }
            }
            grid(Lines)
            {
                Caption = 'Lines';
                field(Name; Rec.Name) { }
            }
            label(Hint)
            {
                Caption = 'Hint';
            }
            usercontrol(Addin; "NB Addin")
            {
                Visible = true;
            }
        }
    }
}

controladdin "NB Addin"
{
}

// No PageType and no views: no AL0537.
page 50110 "NB No Type"
{
    SourceTable = "NB Row";

    layout
    {
        area(Content)
        {
            field(Id; Rec.Id) { }
        }
    }
}

// A view with a layout and SharedLayout = false added by a page extension and by a page customization of a List page.
pageextension 50111 "NB Layout View Ext" extends "NB Views List"
{
    views
    {
        addfirst
        {
            view(ExtensionLayout)
            {
                SharedLayout = false;
                layout
                {
                    modify(Name) { Visible = false; }
                }
            }
        }
    }
}

pagecustomization "NB Views Customization" customizes "NB Views List"
{
    views
    {
        addlast
        {
            view(CustomizationLayout)
            {
                SharedLayout = false;
                layout
                {
                    modify(Name) { Visible = false; }
                }
            }
        }
    }
}

// The same views added by a page extension and by a page customization of a List page of another app, and a view with
// filters only: they compile. Cases 4770, 4771, 4773 and 4774 measure the AL0577 of SharedLayout absent and true on a List
// page of the System Application, the Base Application and an app that is not Microsoft's; the check judges a List page
// of any other app, and these views give no AL0577.
pageextension 50112 "NB Dep Layout View Ext" extends "NB Dep Views List"
{
    views
    {
        addfirst
        {
            view(DepExtensionLayout)
            {
                SharedLayout = false;
                layout
                {
                    modify(Name) { Visible = false; }
                }
            }
            view(DepExtensionFilters)
            {
                Filters = where(Id = const(1));
            }
        }
    }
}

pagecustomization "NB Dep Views Customization" customizes "NB Dep Views List"
{
    views
    {
        addlast
        {
            view(DepCustomizationLayout)
            {
                SharedLayout = false;
                layout
                {
                    modify(Name) { Visible = false; }
                }
            }
        }
    }
}
