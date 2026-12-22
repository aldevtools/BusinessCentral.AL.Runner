codeunit 52455 "NXL Tests"
{
    Subtype = Test;

    local procedure Start()
    var
        Row: Record "NXL Row";
        Cop: Record "NXL Copies";
        Log: Codeunit "NXL Log";
    begin
        Row.DeleteAll();
        Row.K := 'OLD';
        Row.A := 'stA';
        Row.B := 'stB';
        Row.Insert(false);
        Cop.DeleteAll();
        Cop.K := 'OLD';
        Cop.A := 'stA';
        Cop.B := 'stB';
        Cop.Insert(false);
        Log.Reset();
    end;

    local procedure Check(Want: Text)
    var
        Log: Codeunit "NXL Log";
    begin
        if Log.All() <> Want then
            Error('got %1', Log.All());
    end;

    [Test]
    procedure LoadFields_Get_Insert()
    var
        R: Record "NXL Row";
        O: Record "NXL Row";
    begin
        Start();
        R.SetLoadFields(A);
        R.Get('OLD');
        R.K := 'NEW';
        R.Insert(true);
        Check('E.BI R=NEW/stA/stB X=NEW/stA/stB;T.I R=NEW/stA/stB X=NEW/stA/stB;E.I R=NEW/stA/stB X=NEW/stA/stB;E.AI R=NEW/stA/stB X=NEW/stA/stB;');
    end;

    [Test]
    procedure LoadFields_FindFirst_Insert()
    var
        R: Record "NXL Row";
        O: Record "NXL Row";
    begin
        Start();
        R.SetLoadFields(A);
        R.FindFirst();
        R.K := 'NEW';
        R.Insert(true);
        Check('E.BI R=NEW/stA/stB X=NEW/stA/stB;T.I R=NEW/stA/stB X=NEW/stA/stB;E.I R=NEW/stA/stB X=NEW/stA/stB;E.AI R=NEW/stA/stB X=NEW/stA/stB;');
    end;

    [Test]
    procedure LoadFields_Get_Delete()
    var
        R: Record "NXL Row";
        O: Record "NXL Row";
    begin
        Start();
        R.SetLoadFields(A);
        R.Get('OLD');
        R.Delete(true);
        Check('E.BD R=OLD/stA/stB X=OLD/stA/stB;T.D R=OLD/stA/stB X=OLD/stA/stB;E.D R=OLD/stA/stB X=OLD/stA/stB;E.AD R=OLD/stA/stB X=OLD/stA/stB;');
    end;

    [Test]
    procedure LoadFields_FindFirst_Delete()
    var
        R: Record "NXL Row";
        O: Record "NXL Row";
    begin
        Start();
        R.SetLoadFields(A);
        R.FindFirst();
        R.Delete(true);
        Check('E.BD R=OLD/stA/stB X=OLD/stA/stB;T.D R=OLD/stA/stB X=OLD/stA/stB;E.D R=OLD/stA/stB X=OLD/stA/stB;E.AD R=OLD/stA/stB X=OLD/stA/stB;');
    end;

    [Test]
    procedure LoadFields_OtherModB_Delete()
    var
        R: Record "NXL Row";
        O: Record "NXL Row";
    begin
        Start();
        R.SetLoadFields(A);
        R.Get('OLD');
        O.Get('OLD');
        O.B := 'chgB';
        O.Modify(false);
        R.Delete(true);
        Check('E.BD R=OLD/stA/chgB X=OLD/stA/chgB;T.D R=OLD/stA/chgB X=OLD/stA/chgB;E.D R=OLD/stA/chgB X=OLD/stA/chgB;E.AD R=OLD/stA/chgB X=OLD/stA/chgB;');
    end;

    [Test]
    procedure LoadFields_AssignB_Delete()
    var
        R: Record "NXL Row";
        O: Record "NXL Row";
    begin
        Start();
        R.SetLoadFields(A);
        R.Get('OLD');
        R.B := 'asB';
        R.Delete(true);
        Check('E.BD R=OLD/stA/asB X=OLD/stA/asB;T.D R=OLD/stA/asB X=OLD/stA/asB;E.D R=OLD/stA/asB X=OLD/stA/asB;E.AD R=OLD/stA/asB X=OLD/stA/asB;');
    end;

    [Test]
    procedure Copy_Insert()
    var
        R: Record "NXL Row";
        O: Record "NXL Row";
    begin
        Start();
        O.Get('OLD');
        R.Copy(O);
        R.K := 'NEW';
        R.Insert(true);
        Check('E.BI R=NEW/stA/stB X=NEW/stA/stB;T.I R=NEW/stA/stB X=NEW/stA/stB;E.I R=NEW/stA/stB X=NEW/stA/stB;E.AI R=NEW/stA/stB X=NEW/stA/stB;');
    end;

    [Test]
    procedure Copy_Delete()
    var
        R: Record "NXL Row";
        O: Record "NXL Row";
    begin
        Start();
        O.Get('OLD');
        R.Copy(O);
        R.Delete(true);
        Check('E.BD R=OLD/stA/stB X=OLD/stA/stB;T.D R=OLD/stA/stB X=OLD/stA/stB;E.D R=OLD/stA/stB X=OLD/stA/stB;E.AD R=OLD/stA/stB X=OLD/stA/stB;');
    end;

    [Test]
    procedure CopyOfPartial_Delete()
    var
        R: Record "NXL Row";
        O: Record "NXL Row";
    begin
        Start();
        O.SetLoadFields(A);
        O.Get('OLD');
        R.Copy(O);
        R.Delete(true);
        Check('E.BD R=OLD/stA/stB X=OLD/stA/stB;T.D R=OLD/stA/stB X=OLD/stA/stB;E.D R=OLD/stA/stB X=OLD/stA/stB;E.AD R=OLD/stA/stB X=OLD/stA/stB;');
    end;

    [Test]
    procedure Assign_Delete()
    var
        R: Record "NXL Row";
        O: Record "NXL Row";
    begin
        Start();
        O.Get('OLD');
        R := O;
        R.Delete(true);
        Check('E.BD R=OLD/stA/stB X=OLD/stA/stB;T.D R=OLD/stA/stB X=OLD/stA/stB;E.D R=OLD/stA/stB X=OLD/stA/stB;E.AD R=OLD/stA/stB X=OLD/stA/stB;');
    end;

    [Test]
    procedure TransferFields_Insert()
    var
        R: Record "NXL Row";
        O: Record "NXL Row";
    begin
        Start();
        O.Get('OLD');
        R.TransferFields(O);
        R.K := 'NEW';
        R.Insert(true);
        Check('E.BI R=NEW/stA/stB X=NEW/stA/stB;T.I R=NEW/stA/stB X=NEW/stA/stB;E.I R=NEW/stA/stB X=NEW/stA/stB;E.AI R=NEW/stA/stB X=NEW/stA/stB;');
    end;

    [Test]
    procedure Keep_LoadFields_Modify()
    var
        R: Record "NXL Row";
        O: Record "NXL Row";
    begin
        Start();
        R.SetLoadFields(A);
        R.Get('OLD');
        R.Modify(true);
        Check('');
    end;

    [Test]
    procedure Keep_LoadFields_InsertFalse()
    var
        R: Record "NXL Row";
        O: Record "NXL Row";
    begin
        Start();
        R.SetLoadFields(A);
        R.Get('OLD');
        R.K := 'NEW';
        R.Insert(false);
        Check('');
    end;

    [Test]
    procedure Keep_LoadFields_DeleteAll()
    var
        R: Record "NXL Row";
        O: Record "NXL Row";
    begin
        Start();
        R.SetLoadFields(A);
        R.DeleteAll(true);
        Check('E.BD R=OLD/stA/stB X=OLD/stA/stB;T.D R=OLD/stA/stB X=OLD/stA/stB;E.D R=OLD/stA/stB X=OLD/stA/stB;E.AD R=OLD/stA/stB X=OLD/stA/stB;');
    end;

    [Test]
    procedure Keep_Copy_DeleteAll()
    var
        R: Record "NXL Row";
        O: Record "NXL Row";
    begin
        Start();
        R.Copy(O);
        R.DeleteAll(true);
        Check('E.BD R=OLD/stA/stB X=OLD/stA/stB;T.D R=OLD/stA/stB X=OLD/stA/stB;E.D R=OLD/stA/stB X=OLD/stA/stB;E.AD R=OLD/stA/stB X=OLD/stA/stB;');
    end;

    [Test]
    procedure Copies_LoadFields_Insert()
    var
        R: Record "NXL Copies";
        O: Record "NXL Copies";
    begin
        Start();
        R.SetLoadFields(A);
        R.Get('OLD');
        R.K := 'NEW';
        R.Insert(true);
        Check('E.BI R=NEW/stA/stB X=NEW/stA/stB;T.I R=NEW/stA/stB X=NEW/stA/stB;E.I R=NEW/stA/stB X=NEW/stA/stB;E.AI R=NEW/stA/stB X=NEW/stA/stB;');
    end;

    [Test]
    procedure Copies_LoadFields_Delete()
    var
        R: Record "NXL Copies";
    begin
        Start();
        R.SetLoadFields(A);
        R.Get('OLD');
        asserterror R.Delete(true);
        if GetLastErrorCode() <> 'JustInTimeFieldLoad' then
            Error('code %1: %2', GetLastErrorCode(), GetLastErrorText());
        Check('E.BD R=OLD/stA/stB X=OLD/stA/stB;T.D R=OLD/stA/stB X=OLD/stA/stB;E.D R=OLD/stA/stB X=OLD/stA/stB;');
    end;

    // Corpus PR 1864 XRecNotLoadedTests.al :473: after Init the fields that were not loaded are blank, no read of the old row.
    [Test]
    procedure LoadFields_FindFirst_Init_Insert()
    var
        R: Record "NXL Row";
    begin
        Start();
        R.SetLoadFields(A);
        R.FindFirst();
        R.Init();
        R.K := 'NEW';
        R.B := 'asB';
        R.Insert(true);
        Check('E.BI R=NEW//asB X=NEW//asB;T.I R=NEW//asB X=NEW//asB;E.I R=NEW//asB X=NEW//asB;E.AI R=NEW//asB X=NEW//asB;');
    end;
}
