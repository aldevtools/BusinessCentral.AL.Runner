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

// Variables of kinds the store holds besides rows: report and page arrays, a data item report, a Dialog with a field, Boolean collections.
codeunit 78651 "NCA Kind Store"
{
    var
        TempRow: Record "NCA Row" temporary;
        Rps: array[2] of Report "NCA Report";
        Pgs: array[2] of Page "NCA Page";
        Dlg: Dialog;
        Bools: List of [Boolean];
        ByInt: Dictionary of [Integer, Boolean];
        ByText: Dictionary of [Text, Boolean];
        ByCode: Dictionary of [Code[10], Boolean];
        Fld: Integer;
        Num: Integer;

    procedure UseIt(What: Integer)
    begin
        TempRow.No := 1;
        TempRow.Insert();
        Num := 7;
        case What of
            1: Rps[1].Mark();
            2: Pgs[1].Mark();
            3:
                begin
                    Dlg.Open('#1##', Fld);
                    Dlg.Close();
                end;
            4:
                begin
                    Bools.Add(true);
                    ByInt.Add(1, true);
                    ByText.Add('a', true);
                    ByCode.Add('A', true);
                end;
        end;
    end;

    procedure State(): Text
    begin
        exit('rows=' + Format(TempRow.Count()) + ' num=' + Format(Num) + ' report=' + Format(Rps[1].Get()) + ' page=' + Format(Pgs[1].Get()) +
          ' bools=' + Format(Bools.Count() + ByInt.Count() + ByText.Count() + ByCode.Count()));
    end;
}

codeunit 78652 "NCA Kind Owner"
{
    var
        S: Codeunit "NCA Kind Store";

    procedure Run(What: Integer): Text
    begin
        S.UseIt(What);
        ClearAll();
        exit(S.State());
    end;
}

// ClearAll over a store another variable holds, with no temporary record: a report variable alone or in an array.
report 78644 "NCA Walk Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;

    trigger OnPreReport()
    begin
        Num += 100;
    end;

    procedure SetNum(NewNum: Integer)
    begin
        Num := NewNum;
    end;

    procedure GetNum(): Integer
    begin
        exit(Num);
    end;

    var
        Num: Integer;
}

codeunit 78653 "NCA Walk Report Store"
{
    var
        Rep: Report "NCA Walk Report";
        Num: Integer;

    procedure Prime()
    begin
        Num := 3;
    end;

    procedure UseProcedure()
    begin
        Rep.SetNum(5);
    end;

    procedure UseRequestPage()
    begin
        Rep.SetNum(5);
        Rep.UseRequestPage(false);
    end;

    procedure UseRun()
    begin
        Rep.SetNum(5);
        Rep.Run();
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('num=%1 report=%2', Num, Rep.GetNum()));
    end;
}

codeunit 78654 "NCA Walk Report Array Store"
{
    var
        Reps: array[2] of Report "NCA Walk Report";
        Num: Integer;

    procedure Prime()
    begin
        Num := 3;
    end;

    procedure UseProcedure()
    begin
        Reps[1].SetNum(5);
        Reps[2].SetNum(6);
    end;

    procedure UseRequestPage()
    begin
        UseProcedure();
        Reps[1].UseRequestPage(false);
        Reps[2].UseRequestPage(false);
    end;

    procedure UseRun()
    begin
        UseProcedure();
        Reps[1].Run();
        Reps[2].Run();
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('num=%1 first=%2 second=%3', Num, Reps[1].GetNum(), Reps[2].GetNum()));
    end;
}

// ClearAll over an instance that several globals of the test codeunit reach: reset once, every link kept.
interface "NCA Shared Face"
{
    procedure Prime(NewNum: Integer);
    procedure State(): Text;
}

codeunit 78675 "NCA Shared Store" implements "NCA Shared Face"
{
    var
        Num: Integer;

    procedure Prime(NewNum: Integer)
    begin
        Num := NewNum;
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('num=%1', Num));
    end;
}

codeunit 78676 "NCA Shared Root"
{
    var
        Node: Codeunit "NCA Shared Store";
        Num: Integer;

    procedure Link(var NewNode: Codeunit "NCA Shared Store")
    begin
        Node := NewNode;
    end;

    procedure Prime(NewNum: Integer)
    begin
        Num := NewNum;
    end;

    procedure State(): Text
    begin
        exit(StrSubstNo('root=%1 node[%2]', Num, Node.State()));
    end;
}
