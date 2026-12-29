// The shapes of review round 1, measured on a local BC with a standalone app set (cells A_*, B1, B2, C1, C3, C5).
table 61880 "NB R1 Doc"
{
    fields
    {
        field(1; No; Integer) { }
        field(2; HeadNo; Integer) { }
    }
    keys { key(PK; No) { } }
}

codeunit 61881 "NB R1 Log"
{
    SingleInstance = true;

    var
        L: Text;

    procedure Add(E: Text)
    begin
        L += E + ';';
    end;

    procedure Take() T: Text
    begin
        T := L;
        L := '';
    end;
}

report 61882 "NB R1 Report"
{
    dataset
    {
        dataitem(Root; "NB R1 Doc")
        {
            DataItemTableView = where(No = const(1));
            column(R; No) { }
            dataitem(Mid; "NB R1 Doc")
            {
                DataItemLink = HeadNo = field(No);
                column(M; No) { }
                dataitem(Par; "NB R1 Doc")
                {
                    DataItemLink = HeadNo = field(No);
                    column(P; No) { }
                }
            }
        }
    }
    requestpage
    {
        layout
        {
            area(Content)
            {
                field(Shown; V) { ApplicationArea = All; }
            }
        }
    }

    var
        V: Integer;
}

// The owner of the item "Added": no requestpage section.
reportextension 61883 "NB R1 Owner" extends "NB R1 Report"
{
    dataset
    {
        add(Root) { column(COwner; 7) { } }
        addfirst(Par)
        {
            dataitem(Added; "NB R1 Doc")
            {
                DataItemLinkReference = Root;
                DataItemLink = HeadNo = field(No);
                column(XAdded; No) { }

                trigger OnAfterGetRecord()
                var
                    Log: Codeunit "NB R1 Log";
                begin
                    Log.Add('added');
                end;
            }
        }
    }

    trigger OnPreReport()
    var
        Log: Codeunit "NB R1 Log";
    begin
        Log.Add('owner');
    end;
}

// An extension of the same app with a higher object id that uses the owner's item: no requestpage section.
reportextension 61884 "NB R1 Consumer" extends "NB R1 Report"
{
    dataset
    {
        add(Root) { column(CConsumer; 8) { } }
        addlast(Added)
        {
            dataitem(Below; "NB R1 Doc")
            {
                DataItemLinkReference = Added;
                DataItemLink = HeadNo = field(HeadNo);
                column(XBelow; No) { }
            }
        }
    }

    trigger OnPreReport()
    var
        Log: Codeunit "NB R1 Log";
    begin
        Log.Add('consumer');
    end;
}

codeunit 61885 "NB R1 Tests"
{
    Subtype = Test;

    // Main leaves both extensions out of the dataset (they have no requestpage section) or refuses the links.
    [Test]
    [HandlerFunctions('SaveFromPage')]
    procedure SaveFromThePageRunsExtensionsWithoutASection()
    var
        Doc: Record "NB R1 Doc";
        Log: Codeunit "NB R1 Log";
        Rep: Report "NB R1 Report";
        Got: Text;
    begin
        Add(Doc, 1, 0);
        Add(Doc, 2, 1);
        Add(Doc, 3, 2);
        Commit();
        Log.Take();
        Rep.RunModal();
        Got := Log.Take();
        if Got <> 'owner;consumer;added;' then
            Error('trace: %1', Got);
    end;

    local procedure Add(var Doc: Record "NB R1 Doc"; No: Integer; HeadNo: Integer)
    begin
        Doc.No := No;
        Doc.HeadNo := HeadNo;
        Doc.Insert();
    end;

    [RequestPageHandler]
    procedure SaveFromPage(var RequestPage: TestRequestPage "NB R1 Report")
    begin
        RequestPage.SaveAsXml('nb-r1-params.xml', 'nb-r1-data.xml');
    end;
}
