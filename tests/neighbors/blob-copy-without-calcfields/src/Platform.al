// Issue 11072: a temporary row the PLATFORM read (a report's dataitem loop, a page, an XMLport's export) and a stale temporary Modify.
// Corpus pull request 2451, BlobReadByPlatform.al. Shared_StaleModify_OtherKey and Copy_Modify_OwnTemporaryRow have no cell: main's answer.
table 50193 "NB PF Row"
{
    fields { field(1; K; Code[20]) { } field(2; Body; Blob) { } field(3; Note; Text[100]) { } }
    keys { key(PK; K) { } }
}
codeunit 50194 "NB PF Lib"
{
    SingleInstance = true;
    var Seen: Text; Mode: Text; Visited: Integer;
    procedure Start(NewMode: Text) begin Mode := NewMode; Visited := 0; Seen := ''; end;
    procedure Answer(): Text begin exit(Seen); end;
    procedure Seed(var Rec: Record "NB PF Row" temporary)
    var W: Record "NB PF Row" temporary; i: Integer;
    begin
        W.Copy(Rec, true);
        for i := 1 to 3 do begin
            Clear(W);
            W.K := 'T' + Format(i);
            Write(W, 'hello-' + Format(i));
            W.Insert();
        end;
    end;
    procedure Write(var Rec: Record "NB PF Row" temporary; Content: Text)
    var OutS: OutStream;
    begin
        Clear(Rec.Body);
        Rec.Body.CreateOutStream(OutS);
        OutS.WriteText(Content);
    end;
    procedure Row(var Rec: Record "NB PF Row" temporary)
    begin
        Visited += 1;
        if (Mode = 'first-calc') and (Visited = 1) then Rec.CalcFields(Body);
        if Mode in ['first-copy', 'first-rekey', 'first-calc'] then At(Rec, 1);
        if Mode in ['later-copy', 'later-rekey'] then At(Rec, 2);
    end;
    procedure After(var Rec: Record "NB PF Row" temporary)
    begin
        if Mode.StartsWith('after') then begin Visited := 0; At(Rec, 0); end;
    end;
    local procedure At(var Rec: Record "NB PF Row" temporary; Wanted: Integer)
    var C: Record "NB PF Row" temporary;
    begin
        if Visited <> Wanted then exit;
        Seen := Rec.K + ' ';
        if Mode.EndsWith('rekey') then begin
            Rec.K := CopyStr(Rec.K + 'A', 1, 20);
            Rec.Insert();
            Rec.CalcFields(Body);
            Seen += Show(Rec);
            exit;
        end;
        C := Rec;
        C.K := CopyStr(Rec.K + 'A', 1, 20);
        C.Insert();
        C.CalcFields(Body);
        Seen += Show(C);
    end;
    procedure Show(var Rec: Record "NB PF Row" temporary): Text
    var InS: InStream; Content: Text;
    begin
        if Rec.Body.HasValue() then begin
            Rec.Body.CreateInStream(InS);
            InS.ReadText(Content);
        end;
        exit(StrSubstNo('%1[%2]', Rec.Body.HasValue(), Content));
    end;
}
report 50195 "NB PF Report"
{
    ProcessingOnly = true;
    UseRequestPage = false;
    dataset
    {
        dataitem(Item; "NB PF Row")
        {
            UseTemporary = true;
            trigger OnPreDataItem() begin Lib.Seed(Item); end;
            trigger OnAfterGetRecord() begin Lib.Row(Item); end;
            trigger OnPostDataItem() begin Lib.After(Item); end;
        }
    }
    var Lib: Codeunit "NB PF Lib";
}
xmlport 50196 "NB PF Export"
{
    Direction = Export;
    UseRequestPage = false;
    schema
    {
        textelement(Root)
        {
            tableelement(Item; "NB PF Row")
            {
                UseTemporary = true;
                fieldelement(No; Item.K) { }
                trigger OnPreXmlItem() begin Lib.Seed(Item); end;
                trigger OnAfterGetRecord() begin Lib.Row(Item); end;
            }
        }
    }
    trigger OnPostXmlPort() begin Lib.After(Item); end;
    var Lib: Codeunit "NB PF Lib";
}
page 50197 "NB PF Page"
{
    PageType = List;
    SourceTable = "NB PF Row";
    SourceTableTemporary = true;
    layout { area(Content) { repeater(Rows) { field(K; Rec.K) { ApplicationArea = All; } } } }
    actions
    {
        area(Processing)
        {
            action(CopyRow) { ApplicationArea = All; trigger OnAction() begin Lib.Row(Rec); end; }
        }
    }
    trigger OnOpenPage() begin Lib.Seed(Rec); end;
    var Lib: Codeunit "NB PF Lib";
}
table 50198 "NB PF Out"
{
    fields { field(1; K; Integer) { } field(2; Data; Blob) { } }
    keys { key(PK; K) { } }
}
codeunit 50199 "NB PF Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB PF Lib";
        L: Codeunit "NB BI Lib";

    [Test]
    procedure Report_First_Copy()
    begin
        RunReport('first-copy', 'T1 No[]');
    end;

    [Test]
    procedure Report_First_Rekey()
    begin
        RunReport('first-rekey', 'T1 No[]');
    end;

    [Test]
    procedure Report_Later_Copy()
    begin
        RunReport('later-copy', 'T2 No[]');
    end;

    [Test]
    procedure Report_Later_Rekey()
    begin
        RunReport('later-rekey', 'T2 No[]');
    end;

    [Test]
    procedure Report_After_Copy()
    begin
        RunReport('after-copy', 'T3 No[]');
    end;

    [Test]
    procedure Report_After_Rekey()
    begin
        RunReport('after-rekey', 'T3 No[]');
    end;

    [Test]
    procedure Report_First_CalcFields()
    begin
        RunReport('first-calc', 'T1 Yes[hello-1]');
    end;

    [Test]
    procedure XmlPort_First_Copy()
    begin
        RunXml('first-copy', 'T1 No[]');
    end;

    [Test]
    procedure XmlPort_First_Rekey()
    begin
        RunXml('first-rekey', 'T1 No[]');
    end;

    [Test]
    procedure XmlPort_Later_Copy()
    begin
        RunXml('later-copy', 'T2 No[]');
    end;

    [Test]
    procedure XmlPort_Later_Rekey()
    begin
        RunXml('later-rekey', 'T2 No[]');
    end;

    [Test]
    procedure XmlPort_After_Copy()
    begin
        RunXml('after-copy', 'T3 No[]');
    end;

    [Test]
    procedure XmlPort_After_Rekey()
    begin
        RunXml('after-rekey', 'T3 No[]');
    end;

    [Test]
    procedure XmlPort_First_CalcFields()
    begin
        RunXml('first-calc', 'T1 Yes[hello-1]');
    end;

    [Test]
    procedure Page_Open_Copy()
    var P: TestPage "NB PF Page";
    begin
        Lib.Start('first-copy');
        P.OpenView();
        P.CopyRow.Invoke();
        P.Close();
        L.Expect(Lib.Answer(), 'T1 No[]');
    end;

    [Test]
    procedure Page_Next_Copy()
    var P: TestPage "NB PF Page";
    begin
        Lib.Start('first-copy');
        P.OpenView();
        P.Next(); P.CopyRow.Invoke();
        P.Close();
        L.Expect(Lib.Answer(), 'T2 No[]');
    end;

    [Test]
    procedure Page_Previous_Copy()
    var P: TestPage "NB PF Page";
    begin
        Lib.Start('first-copy');
        P.OpenView();
        P.Next(); P.Next(); P.Previous(); P.CopyRow.Invoke();
        P.Close();
        L.Expect(Lib.Answer(), 'T2 No[]');
    end;

    [Test]
    procedure Page_Last_Copy()
    var P: TestPage "NB PF Page";
    begin
        Lib.Start('first-copy');
        P.OpenView();
        P.Last(); P.CopyRow.Invoke();
        P.Close();
        L.Expect(Lib.Answer(), 'T3 No[]');
    end;

    [Test]
    procedure Shared_Get_StaleModify()
    var A: Record "NB PF Row" temporary; B: Record "NB PF Row" temporary;
    begin
        Lib.Seed(A);
        A.Get('T1');
        B.Copy(A, true);
        B.Get('T1');
        Lib.Write(B, 'changed');
        B.Modify();
        A.Note := 'by A';
        A.Modify();
        B.Get('T1');
        B.CalcFields(Body);
        L.Expect(B.Note + ' ' + Lib.Show(B), 'by A Yes[changed]');
    end;

    [Test]
    procedure Shared_FindSet_StaleModify()
    var A: Record "NB PF Row" temporary; B: Record "NB PF Row" temporary;
    begin
        Lib.Seed(A);
        A.FindSet();
        B.Copy(A, true);
        B.Get('T1');
        Lib.Write(B, 'changed');
        B.Modify();
        A.Note := 'by A';
        A.Modify();
        B.Get('T1');
        B.CalcFields(Body);
        L.Expect(B.Note + ' ' + Lib.Show(B), 'by A Yes[changed]');
    end;

    [Test]
    procedure Shared_StaleModify_OtherKey()
    var A: Record "NB PF Row" temporary; B: Record "NB PF Row" temporary;
    begin
        Lib.Seed(A);
        A.Get('T1');
        B.Copy(A, true);
        B.Get('T2');
        Lib.Write(B, 'changed');
        B.Modify();
        A.K := 'T2';
        A.Note := 'by A';
        A.Modify();
        B.Get('T2');
        B.CalcFields(Body);
        L.Expect(B.Note + ' ' + Lib.Show(B), 'by A Yes[hello-1]');
    end;

    [Test]
    procedure Copy_Modify_OwnTemporaryRow()
    var A: Record "NB PF Row" temporary; C: Record "NB PF Row" temporary;
    begin
        Lib.Seed(A);
        C.K := 'T1';
        Lib.Write(C, 'own');
        C.Insert();
        A.Get('T1');
        C := A;
        C.Modify();
        C.Get('T1');
        C.CalcFields(Body);
        L.Expect(Lib.Show(C), 'Yes[hello-1]');
    end;

    local procedure RunReport(Mode: Text; Want: Text)
    begin
        Lib.Start(Mode);
        Report.Run(Report::"NB PF Report", false);
        L.Expect(Lib.Answer(), Want);
    end;

    local procedure RunXml(Mode: Text; Want: Text)
    var O: Record "NB PF Out" temporary; OutS: OutStream;
    begin
        Lib.Start(Mode);
        O.Data.CreateOutStream(OutS);
        Xmlport.Export(Xmlport::"NB PF Export", OutS);
        L.Expect(Lib.Answer(), Want);
    end;
}
