// Issue 11072: a Modify of a temporary record whose Blob was never loaded keeps the stored Blob, whatever the record's key, filters and
// source. Corpus pull request 2465, BlobModifyUnloadedTemp.al. The rows are those of "NB PF Lib": T1 to T3 with 'hello-1' to 'hello-3'.
// XmlPortRoot_Once: the runner refuses a UseTemporary root with MaxOccurs = Once before it runs, on main too.
xmlport 50187 "NB BM Once"
{
    Direction = Export;
    UseRequestPage = false;
    schema
    {
        tableelement(Item; "NB PF Row")
        {
            UseTemporary = true;
            MinOccurs = Zero;
            MaxOccurs = Once;
            fieldelement(No; Item.K) { }
            trigger OnPreXmlItem() begin Lib.Seed(Item); end;
        }
    }
    trigger OnPostXmlPort() begin Lib.After(Item); end;
    var Lib: Codeunit "NB PF Lib";
}
codeunit 50100 "NB BM Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Lib: Codeunit "NB PF Lib";
        L: Codeunit "NB BI Lib";

    [Test]
    procedure Other_Assign_NeverRead()
    begin
        Other(false, false);
    end;

    [Test]
    procedure Other_Assign_AfterGet()
    begin
        Other(false, true);
    end;

    [Test]
    procedure Other_Copy_NeverRead()
    begin
        Other(true, false);
    end;

    [Test]
    procedure Other_Copy_AfterGet()
    begin
        Other(true, true);
    end;

    [Test]
    procedure Shared_Assign_NeverRead()
    begin
        Shared(false);
    end;

    [Test]
    procedure Shared_Assign_AfterGet()
    begin
        Shared(true);
    end;

    [Test]
    procedure Stale_FilterAfterGet()
    begin
        Stale('filter');
    end;

    [Test]
    procedure Stale_RowOutsideFilter()
    begin
        Stale('outside');
    end;

    [Test]
    procedure Stale_Reset()
    begin
        Stale('reset');
    end;

    [Test]
    procedure Stale_SetView()
    begin
        Stale('view');
    end;

    [Test]
    procedure Stale_KeyChangedAndBack()
    begin
        Stale('key');
    end;

    [Test]
    procedure Stale_OtherRowsKey()
    var A: Record "NB PF Row" temporary;
    begin
        Lib.Seed(A);
        A.Get('T1');
        A.K := 'T2';
        A.Note := 'by A';
        A.Modify();
        L.Expect(Stored(A, 'T2') + ' ' + Stored(A, 'T1'), 'by A Yes[hello-2]  Yes[hello-1]');
    end;

    [Test]
    procedure Get_Copy_Insert()
    var A: Record "NB PF Row" temporary; C: Record "NB PF Row" temporary;
    begin
        Lib.Seed(A);
        A.Get('T1');
        C.Copy(A);
        C.K := 'X';
        C.Insert();
        L.Expect(Stored(C, 'X'), ' No[]');
    end;

    [Test]
    procedure Get_ByValue_Insert()
    var A: Record "NB PF Row" temporary;
    begin
        Lib.Seed(A);
        A.Get('T1');
        InsertByValue(A);
    end;

    [Test]
    procedure Modify_AfterCalcFields()
    var A: Record "NB PF Row" temporary;
    begin
        Lib.Seed(A);
        A.Get('T1');
        A.CalcFields(Body);
        A.K := 'T2';
        A.Modify();
        L.Expect(Stored(A, 'T2'), ' Yes[hello-1]');
    end;

    [Test]
    procedure XmlPortRoot_Once()
    var O: Record "NB PF Out" temporary; OutS: OutStream;
    begin
        Lib.Start('after-copy');
        O.Data.CreateOutStream(OutS);
        Xmlport.Export(Xmlport::"NB BM Once", OutS);
        L.Expect(Lib.Answer(), 'T2 No[]');
    end;

    local procedure InsertByValue(R: Record "NB PF Row" temporary)
    begin
        R.K := 'Y';
        R.Insert();
        L.Expect(Stored(R, 'Y'), ' No[]');
    end;

    local procedure Other(Copied: Boolean; ReadFirst: Boolean)
    var A: Record "NB PF Row" temporary; C: Record "NB PF Row" temporary;
    begin
        Lib.Seed(A);
        Lib.Seed(C);
        Change(C, 'own');
        if ReadFirst then C.Get('T1');
        A.Get('T1');
        if Copied then C.Copy(A) else C := A;
        C.Note := 'copy';
        C.Modify();
        L.Expect(Stored(C, 'T1'), 'copy Yes[own]');
    end;

    local procedure Shared(ReadFirst: Boolean)
    var A: Record "NB PF Row" temporary; C: Record "NB PF Row" temporary;
    begin
        Lib.Seed(A);
        C.Copy(A, true);
        if ReadFirst then C.Get('T1');
        A.Get('T1');
        Change(A, 'changed');
        C := A;
        C.Note := 'copy';
        C.Modify();
        L.Expect(Stored(A, 'T1'), 'copy Yes[changed]');
    end;

    [Test]
    procedure LeftEmpty_OwnContent()
    begin
        LeftEmpty('own');
    end;

    [Test]
    procedure LeftEmpty_OtherModify()
    begin
        LeftEmpty('other');
    end;

    [Test]
    procedure LeftEmpty_SameModify()
    begin
        LeftEmpty('same');
    end;

    [Test]
    procedure LeftEmpty_Rename()
    begin
        LeftEmpty('rename');
    end;

    [Test]
    procedure LeftEmpty_LoadedControl()
    begin
        LeftEmpty('loaded');
    end;

    local procedure LeftEmpty(Form: Text)
    var A: Record "NB PF Row" temporary; B: Record "NB PF Row" temporary; W: Record "NB PF Row" temporary;
    begin
        Lib.Seed(A);
        B.Copy(A, true);
        A.Get('T1');
        if Form = 'rename' then
            A.Rename('T9')
        else begin
            A.K := 'T9';
            A.Insert();
        end;
        if Form = 'same' then begin
            A.Note := 'b';
            A.Modify();
        end else begin
            if Form = 'own' then B.Get('T1') else B.Get('T2');
            if Form = 'loaded' then B.CalcFields(Body);
            B.K := 'T9';
            B.Note := 'b';
            B.Modify();
        end;
        W.Copy(A, true);
        W.Reset();
        W.Get('T9');
        L.Expect(Format(W.Body.HasValue()), 'Yes');
        if Form = 'loaded' then
            L.Expect(Stored(A, 'T9'), 'b Yes[hello-2]')
        else
            L.Expect(Stored(A, 'T9'), 'b No[]');
    end;

    local procedure Stale(Form: Text)
    var A: Record "NB PF Row" temporary;
    begin
        Lib.Seed(A);
        if Form = 'outside' then A.SetRange(Note, 'x');
        A.Get('T1');
        Change(A, 'changed');
        case Form of
            'filter': A.SetRange(Note, '');
            'reset': A.Reset();
            'view': A.SetView('WHERE(Note=FILTER(z))');
            'key': begin A.K := 'T2'; A.K := 'T1'; end;
        end;
        A.Note := 'by A';
        A.Modify();
        L.Expect(Stored(A, 'T1'), 'by A Yes[changed]');
    end;

    local procedure Change(var Rec: Record "NB PF Row" temporary; Content: Text)
    var W: Record "NB PF Row" temporary;
    begin
        W.Copy(Rec, true);
        W.Reset();
        W.Get('T1');
        Lib.Write(W, Content);
        W.Modify();
    end;

    local procedure Stored(var Rec: Record "NB PF Row" temporary; Name: Code[20]): Text
    var R: Record "NB PF Row" temporary;
    begin
        R.Copy(Rec, true);
        R.Reset();
        R.Get(Name);
        R.CalcFields(Body);
        exit(R.Note + ' ' + Lib.Show(R));
    end;
}
