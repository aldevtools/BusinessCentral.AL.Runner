codeunit 51754 "NXC Tests"
{
    Subtype = Test;

    var
        Log: Codeunit "NXC Log";

    [Test]
    procedure Insert_TableProc()
    var
        R: Record "NXC Row";
        TmpR: Record "NXC Row" temporary;
    begin
        Seed(R);
        Log.Reset('T.I', 'proc');
        DoOp(R, 1);
        Check('E.BI x=buf| ; P x=buf| ; E.AI x=buf|');
    end;

    [Test]
    procedure Insert_AssignThenTableProc()
    var
        R: Record "NXC Row";
        TmpR: Record "NXC Row" temporary;
    begin
        Seed(R);
        Log.Reset('T.I', 'assignproc');
        DoOp(R, 1);
        Check('E.BI x=buf| ; P x=buf| ; E.AI x=buf|');
    end;

    [Test]
    procedure Insert_AssignThenValidateW()
    var
        R: Record "NXC Row";
        TmpR: Record "NXC Row" temporary;
    begin
        Seed(R);
        Log.Reset('T.I', 'assignvalw');
        DoOp(R, 1);
        Check('E.BI x=buf| ; VW x=buf ; E.AI x=buf|');
    end;

    [Test]
    procedure Insert_SetRangeBefore_Normal()
    var
        R: Record "NXC Row";
        TmpR: Record "NXC Row" temporary;
    begin
        Seed(R);
        Log.Reset('E.BI', 'setrange');
        DoOp(R, 1);
        Check('E.BI x=buf|V: flt ; E.AI x=buf|V: flt');
    end;

    [Test]
    procedure Insert_SetRangeBefore_Temporary()
    var
        R: Record "NXC Row";
        TmpR: Record "NXC Row" temporary;
    begin
        Seed(TmpR);
        Log.Reset('E.BI', 'setrange');
        DoOp(TmpR, 1);
        Check('E.BI x=buf| ; E.AI x=buf|');
    end;

    [Test]
    procedure Insert_SetCurrentKeyThenProc()
    var
        R: Record "NXC Row";
        TmpR: Record "NXC Row" temporary;
    begin
        Seed(R);
        Log.Reset('T.I', 'sck');
        DoOp(R, 1);
        Check('E.BI x=buf| ; P x=| ; E.AI x=buf|');
    end;

    [Test]
    procedure Insert_TransferFieldsThenProc()
    var
        R: Record "NXC Row";
        TmpR: Record "NXC Row" temporary;
    begin
        Seed(R);
        Log.Reset('T.I', 'transferproc');
        DoOp(R, 1);
        Check('E.BI x=buf| ; P x=buf| ; E.AI x=buf|');
    end;

    [Test]
    procedure Delete_TableProc()
    var
        R: Record "NXC Row";
        TmpR: Record "NXC Row" temporary;
    begin
        Seed(R);
        Log.Reset('T.D', 'proc');
        DoOp(R, 2);
        Check('P x=buf|');
    end;

    [Test]
    procedure Modify_AssignThenTableProc()
    var
        R: Record "NXC Row";
        TmpR: Record "NXC Row" temporary;
    begin
        Seed(R);
        Log.Reset('T.M', 'assignproc');
        DoOp(R, 3);
        Check('P x=buf|');
    end;

    [Test]
    procedure Modify_AssignThenValidateW()
    var
        R: Record "NXC Row";
        TmpR: Record "NXC Row" temporary;
    begin
        Seed(R);
        Log.Reset('T.M', 'assignvalw');
        DoOp(R, 3);
        Check('VW x=buf');
    end;

    [Test]
    procedure Modify_Temporary_TableProc()
    var
        R: Record "NXC Row";
        TmpR: Record "NXC Row" temporary;
    begin
        Seed(TmpR);
        Log.Reset('T.M', 'assignproc');
        DoOp(TmpR, 3);
        Check('P x=buf|');
    end;

    [Test]
    procedure Rename_TableProc()
    var
        R: Record "NXC Row";
        TmpR: Record "NXC Row" temporary;
    begin
        Seed(R);
        Log.Reset('T.R', 'proc');
        DoOp(R, 4);
        Check('P x=buf| ; E.AR r= x=');
    end;

    [Test]
    procedure Rename_SetRangeThenAfterRename()
    var
        R: Record "NXC Row";
        TmpR: Record "NXC Row" temporary;
    begin
        Seed(R);
        Log.Reset('T.R', 'setrange');
        DoOp(R, 4);
        Check('E.AR r= x=');
    end;

    [Test]
    procedure Insert_SubscriberValidate()
    var
        R: Record "NXC Row";
        TmpR: Record "NXC Row" temporary;
    begin
        Seed(R);
        Log.Reset('', 'subvalidate');
        DoOp(R, 1);
        Check('E.BI x=buf| ; E.AI x=buf|');
    end;

    [Test]
    procedure Insert_SubscriberFieldCaption()
    var
        R: Record "NXC Row";
        TmpR: Record "NXC Row" temporary;
    begin
        Seed(R);
        Log.Reset('', 'subcaption');
        DoOp(R, 1);
        Check('S V ; E.BI x=buf| ; E.AI x=buf|');
    end;

    [Test]
    procedure Insert_ModifyInOnInsert_StoredSystemId()
    var
        R: Record "NXC Row";
    begin
        Seed(R);
        Log.Reset('T.I', 'modify');
        asserterror DoOp(R, 1);
        if StrPos(GetLastErrorText(), 'You cannot change the value of the SystemId field.') <> 1 then
            Error('got %1', GetLastErrorText());
    end;

    [Test]
    procedure Insert_ModifyInOnInsert_FreshRecord()
    var
        R: Record "NXC Row";
        Fresh: Record "NXC Row";
    begin
        Seed(R);
        Log.Reset('T.I', 'modify');
        Fresh.K := 'NEW';
        Fresh.V := 'buf';
        asserterror Fresh.Insert(true);
        if GetLastErrorCode() <> 'DB:RecordNotFound' then
            Error('got %1 %2', GetLastErrorCode(), GetLastErrorText());
    end;

    local procedure Seed(var R: Record "NXC Row")
    begin
        R.DeleteAll(false);
        R.Init();
        R.K := 'OLD';
        R.V := 'sto';
        R.W := 'sto';
        R.Insert(false);
    end;

    local procedure DoOp(var R: Record "NXC Row"; Op: Integer)
    begin
        case Op of
            1:
                begin
                    R.Init();
                    R.K := 'NEW';
                    R.V := 'buf';
                    R.Insert(true);
                end;
            2:
                begin
                    R.Get('OLD');
                    R.V := 'buf';
                    R.Delete(true);
                end;
            3:
                begin
                    R.Get('OLD');
                    R.V := 'buf';
                    R.Modify(true);
                end;
            4:
                begin
                    R.Get('OLD');
                    R.V := 'buf';
                    R.Rename('REN');
                end;
        end;
    end;

    local procedure Check(Expected: Text)
    begin
        if Log.Dump() <> Expected then
            Error('expected [%1] but was [%2]', Expected, Log.Dump());
    end;

    // The cells call a procedure on Rec and Validate straight from the trigger (corpus PR 1912 XRecRecMethodsSObjects.al:35-70):
    // the copy at the call.
    [Test]
    procedure Insert_TriggerRecProc()
    var
        R: Record "NXC Row";
        TmpR: Record "NXC Row" temporary;
    begin
        Seed(R);
        Log.Reset('T.I', 'trigrecproc');
        DoOp(R, 1);
        Check('E.BI x=buf| ; P x=buf| ; E.AI x=buf|');
    end;

    [Test]
    procedure Insert_TriggerValidateW()
    var
        R: Record "NXC Row";
        TmpR: Record "NXC Row" temporary;
    begin
        Seed(R);
        Log.Reset('T.I', 'trigvalw');
        DoOp(R, 1);
        Check('E.BI x=buf| ; VW x=buf ; E.AI x=buf|');
    end;

    // Rec.Proc() from a procedure the trigger called unqualified: the copy at the call, as in the pinned chain
    // record/validate/XRecTableProcThroughCodeunit.al:104-119 (OnInsert_RecProc :577).
    [Test]
    procedure Insert_RecProcFromTriggerProcedure()
    var
        R: Record "NXC Row";
        TmpR: Record "NXC Row" temporary;
    begin
        Seed(R);
        Log.Reset('T.I', 'recproc');
        DoOp(R, 1);
        Check('E.BI x=buf| ; P x=buf| ; E.AI x=buf|');
    end;
}
