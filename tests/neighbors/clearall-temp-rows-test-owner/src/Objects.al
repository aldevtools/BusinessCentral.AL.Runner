// Neighbor shapes of al-runner issue 11920: ClearAll() keeps the temporary rows of a global codeunit instance.
table 78640 "NCA Row"
{
    fields { field(1; No; Integer) { } }
    keys { key(PK; No) { } }
}

codeunit 78641 "NCA Bound"
{
    EventSubscriberInstance = Manual;
}

page 78642 "NCA Page"
{
    SourceTable = "NCA Row";
    layout { area(Content) { } }

    var
        TempRow: Record "NCA Row" temporary;
        Bnd: Codeunit "NCA Bound";
        N: Integer;

    procedure Mark() begin N := 1; end;
    procedure Get(): Integer begin exit(N); end;
    procedure Give(var T: Record "NCA Row" temporary) begin T.Copy(TempRow, true); end;
    procedure Bind() begin BindSubscription(Bnd); end;
}

report 78643 "NCA Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    dataset { dataitem(Line; "NCA Row") { } }

    var
        N: Integer;

    procedure Mark() begin N := 1; end;
    procedure Get(): Integer begin exit(N); end;
}

xmlport 78644 "NCA XmlPort"
{
    schema { textelement(root) { } }
}

// The setup storage shape of the issue: rows, a Label and a RecordRef.
codeunit 78645 "NCA Setup Store"
{
    var
        TempRow: Record "NCA Row" temporary;
        Saved: List of [Integer];
        Ref: RecordRef;
        NameTxt: Label 'setup', Locked = true;
        Num: Integer;

    procedure Save()
    begin
        TempRow.No := TempRow.Count() + 1;
        TempRow.Insert();
        Saved.Add(Database::"NCA Row");
        Ref.Open(Database::"NCA Row", true);
        Num += 1;
    end;

    procedure State(): Text
    begin
        exit('rows=' + Format(TempRow.Count()) + ' saved=' + Format(Saved.Count()) + ' num=' + Format(Num) + ' ' + NameTxt);
    end;
}

codeunit 78646 "NCA Shown Store"
{
    var
        TempRow: Record "NCA Row" temporary;
        Dlg: Dialog;
        Pg: Page "NCA Page";
        Rp: Report "NCA Report";

    procedure Fill()
    begin
        TempRow.No := 1;
        TempRow.Insert();
    end;

    procedure UseIt(What: Integer)
    var
        Outside: Record "NCA Row" temporary;
    begin
        case What of
            1: Dlg.Open('x');
            2: Pg.Mark();
            3: Rp.Mark();
            4: Pg.Run();
            5: Pg.SetRecord(TempRow);
            6: Pg.SetTableView(TempRow);
            7: Rp.SetTableView(TempRow);
            8: Pg.Bind();
        end;
    end;

    procedure ShareWith(var Target: Record "NCA Row" temporary)
    begin
        Pg.Give(Target);
    end;

    procedure ShareOwn(var Target: Record "NCA Row" temporary)
    begin
        Target.Copy(TempRow, true);
    end;

    procedure State(): Text
    begin
        exit('rows=' + Format(TempRow.Count()) + ' page=' + Format(Pg.Get()) + ' report=' + Format(Rp.Get()));
    end;
}

codeunit 78647 "NCA XmlPort Store"
{
    var
        TempRow: Record "NCA Row" temporary;
        Xml: XmlPort "NCA XmlPort";

    procedure Fill()
    begin
        TempRow.No := 1;
        TempRow.Insert();
    end;
}

// A plain codeunit as the owner of the store, one instance per test.
codeunit 78648 "NCA Owner"
{
    var
        S: Codeunit "NCA Shown Store";
        Outside: Record "NCA Row" temporary;

    procedure Run(What: Integer): Text
    begin
        S.Fill();
        S.UseIt(What);
        if What = 9 then
            S.ShareWith(Outside);
        if What = 10 then
            S.ShareOwn(Outside);
        ClearAll();
        exit(S.State());
    end;
}

codeunit 78649 "NCA Second Holder Owner"
{
    var
        First: Codeunit "NCA Shown Store";
        Second: Codeunit "NCA Shown Store";

    procedure Run(): Text
    begin
        First.Fill();
        Second := First;
        ClearAll();
        exit(First.State());
    end;
}

codeunit 78650 "NCA XmlPort Owner"
{
    var
        S: Codeunit "NCA XmlPort Store";

    procedure Run()
    begin
        S.Fill();
        ClearAll();
    end;
}
