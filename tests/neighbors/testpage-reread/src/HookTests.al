// The expected texts are the results of a local BC.
codeunit 86667 "RH Tests"
{
    Subtype = Test;

    local procedure Init()
    var
        Row: Record "RH Row";
        WRow: Record "RH W Row";
    begin
        Row.DeleteAll();
        Row.Init();
        Row."Line No." := 10000;
        Row.Description := 'a';
        Row.Insert();
        WRow.DeleteAll();
        WRow."Line No." := 1;
        WRow.Insert();
        Commit();
    end;

    local procedure Check(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('%1', Actual);
    end;

    local procedure RunCard(Kind: Integer): Text
    var
        Log: Codeunit "RH Log";
        P: TestPage "RH Card";
        W: TestPage "RH W";
        R: Text;
    begin
        Init();
        W.OpenEdit();
        P.OpenEdit();
        P.GoToKey(10000);
        P.Description.SetValue('typed');
        Log.Arm(Kind);
        asserterror
        begin
            W.Ping.Invoke();
            Log.Add('noerror st=' + Log.Stored());
            Error('X');
        end;
        R := 'e1=' + GetLastErrorText() + ' log=' + Log.Take() + ' st=' + Log.Stored();
        asserterror
        begin
            Log.Add('p=' + P.Description.Value + ' errs=' + Format(P.ValidationErrorCount()));
            Error('X');
        end;
        R += ' shown=' + GetLastErrorText() + Log.Take();
        asserterror
        begin
            W.Ping.Invoke();
            Log.Add('noerror st=' + Log.Stored() + ' p=' + P.Description.Value);
            Error('X');
        end;
        R += ' e2=' + GetLastErrorText() + ' log2=' + Log.Take();
        asserterror
        begin
            P.Close();
            Log.Add('closed st=' + Log.Stored());
            Error('X');
        end;
        R += ' e3=' + GetLastErrorText() + ' log3=' + Log.Take();
        exit(R);
    end;

    local procedure RunList(Kind: Integer): Text
    var
        Log: Codeunit "RH Log";
        P: TestPage "RH List";
        W: TestPage "RH W";
        R: Text;
    begin
        Init();
        W.OpenEdit();
        P.OpenEdit();
        P.GoToKey(10000);
        P.Description.SetValue('typed');
        Log.Arm(Kind);
        asserterror
        begin
            W.Ping.Invoke();
            Log.Add('noerror st=' + Log.Stored());
            Error('X');
        end;
        R := 'e1=' + GetLastErrorText() + ' log=' + Log.Take() + ' st=' + Log.Stored();
        asserterror
        begin
            Log.Add('p=' + P.Description.Value + ' errs=' + Format(P.ValidationErrorCount()));
            Error('X');
        end;
        R += ' shown=' + GetLastErrorText() + Log.Take();
        asserterror
        begin
            W.Ping.Invoke();
            Log.Add('noerror st=' + Log.Stored() + ' p=' + P.Description.Value);
            Error('X');
        end;
        R += ' e2=' + GetLastErrorText() + ' log2=' + Log.Take();
        asserterror
        begin
            P.Close();
            Log.Add('closed st=' + Log.Stored());
            Error('X');
        end;
        R += ' e3=' + GetLastErrorText() + ' log3=' + Log.Take();
        exit(R);
    end;

    local procedure TableHook(): Text
    begin
        exit('e1=X log=[OnModifyRecord subBefore OnModify(st=a) ACTION(st=a) noerror st=a] st=a shown=X[p=typed errs=1] e2=X log2=[ACTION(st=a) noerror st=a p=typed] e3=X log3=[closed st=a]');
    end;

    local procedure PageHook(): Text
    begin
        exit('e1=X log=[OnModifyRecord ACTION(st=a) noerror st=a] st=a shown=X[p=typed errs=1] e2=X log2=[ACTION(st=a) noerror st=a p=typed] e3=X log3=[closed st=a]');
    end;

    local procedure SubscriberHook(): Text
    begin
        exit('e1=X log=[OnModifyRecord subBefore ACTION(st=a) noerror st=a] st=a shown=X[p=typed errs=1] e2=X log2=[ACTION(st=a) noerror st=a p=typed] e3=X log3=[closed st=a]');
    end;

    local procedure ExtensionHook(): Text
    begin
        exit('e1=X log=[OnModifyRecord subBefore OnModify(st=a) extAfter(st=typed) ACTION(st=typed) noerror st=typed] st=a shown=X[p=typed errs=1] e2=X log2=[ACTION(st=a) noerror st=a p=typed] e3=X log3=[closed st=a]');
    end;

    local procedure SavedAtClose(Errs: Text): Text
    begin
        exit('e1=X log=[OnModifyRecord subBefore OnModify(st=a) ACTION(st=a) noerror st=a] st=a shown=X[p=typed errs=' + Errs + '] e2=X log2=[ACTION(st=a) noerror st=a p=typed] e3=X log3=[OnModifyRecord subBefore OnModify(st=a) extAfter(st=typed) closed st=typed]');
    end;

    // The action of the page itself: it does not run after the failed save, and the edit is not saved again.
    local procedure RunSame(Kind: Integer): Text
    var
        Log: Codeunit "RH Log";
        P: TestPage "RH Card";
        R: Text;
    begin
        Init();
        P.OpenEdit();
        P.GoToKey(10000);
        P.Description.SetValue('typed');
        Log.Arm(Kind);
        asserterror
        begin
            P.Here.Invoke();
            Log.Add('noerror st=' + Log.Stored());
            Error('X');
        end;
        R := 'e1=' + GetLastErrorText() + ' log=' + Log.Take() + ' st=' + Log.Stored();
        R += ' p=' + P.Description.Value + ' errs=' + Format(P.ValidationErrorCount()) + ' v1=' + P.GetValidationError(1);
        P.Here.Invoke();
        P.Close();
        R += ' log2=' + Log.Take() + ' st=' + Log.Stored();
        exit(R);
    end;

    local procedure NotRun(Log: Text; ErrorText: Text): Text
    begin
        exit('e1=X log=[OnModifyRecord' + Log + '] st=a p=typed errs=1 v1=' + ErrorText + ' log2=[] st=a');
    end;

    [Test]
    procedure H_DuplicateInsert_Card()
    begin
        Check(RunCard(9), TableHook());
    end;

    [Test]
    procedure H_DuplicateInsert_List()
    begin
        Check(RunList(9), TableHook());
    end;

    [Test]
    procedure H_DuplicateInsertAfter_Card()
    begin
        Check(RunCard(10), ExtensionHook());
    end;

    [Test]
    procedure H_MissingRow_Card()
    begin
        Check(RunCard(11), TableHook());
    end;

    [Test]
    procedure H_FieldError_Card()
    begin
        Check(RunCard(12), TableHook());
    end;

    [Test]
    procedure H_Same_DuplicateInsert()
    begin
        Check(RunSame(9), NotRun(' subBefore OnModify(st=a) noerror st=a', 'The record in table RH Row already exists. Identification fields and values: Line No.=''10000'''));
    end;

    [Test]
    procedure H_Same_DuplicateInsertAfter()
    begin
        Check(RunSame(10), NotRun(' subBefore OnModify(st=a) extAfter(st=typed) noerror st=typed', 'The record in table RH Row already exists. Identification fields and values: Line No.=''10000'''));
    end;

    [Test]
    procedure H_Same_FieldError()
    begin
        Check(RunSame(12), NotRun(' subBefore OnModify(st=a) noerror st=a', 'Description is wrong in RH Row Line No.=''10000''.'));
    end;

    [Test]
    procedure H_Same_PageModify()
    begin
        Check(RunSame(2), NotRun(' noerror st=a', 'page raised'));
    end;

    [Test]
    procedure H_TableModify_Card()
    begin
        Check(RunCard(1), TableHook());
    end;

    [Test]
    procedure H_PageModify_Card()
    begin
        Check(RunCard(2), PageHook());
    end;

    [Test]
    procedure H_TableValidate_Card()
    begin
        Check(RunCard(3), TableHook());
    end;

    [Test]
    procedure H_PageValidate_Card()
    begin
        Check(RunCard(4), PageHook());
    end;

    [Test]
    procedure H_SubBefore_Card()
    begin
        Check(RunCard(5), SubscriberHook());
    end;

    [Test]
    procedure H_ExtAfter_Card()
    begin
        Check(RunCard(6), ExtensionHook());
    end;

    [Test]
    procedure H_TestField_Card()
    begin
        Check(RunCard(7), SavedAtClose('1'));
    end;

    [Test]
    procedure H_EmptyError_Card()
    begin
        Check(RunCard(8), SavedAtClose('0'));
    end;

    [Test]
    procedure H_TableModify_List()
    begin
        Check(RunList(1), TableHook());
    end;

    [Test]
    procedure H_PageModify_List()
    begin
        Check(RunList(2), PageHook());
    end;

    [Test]
    procedure H_TableValidate_List()
    begin
        Check(RunList(3), TableHook());
    end;

    [Test]
    procedure H_PageValidate_List()
    begin
        Check(RunList(4), PageHook());
    end;

    [Test]
    procedure H_SubBefore_List()
    begin
        Check(RunList(5), SubscriberHook());
    end;

    [Test]
    procedure H_ExtAfter_List()
    begin
        Check(RunList(6), ExtensionHook());
    end;

    [Test]
    procedure H_TestField_List()
    begin
        Check(RunList(7), SavedAtClose('1'));
    end;

    [Test]
    procedure H_EmptyError_List()
    begin
        Check(RunList(8), SavedAtClose('0'));
    end;

    // Last in this codeunit: main refuses it, and a refusal marks every later test of the codeunit
    // `ran-after-refused-step`, which would differ from the head for no reason of their own.
    [Test]
    procedure H_Same_MissingRow()
    begin
        Check(RunSame(11), NotRun(' subBefore OnModify(st=a) noerror st=a', 'The RH Row does not exist. Identification fields and values: Line No.=''999'''));
    end;
}
