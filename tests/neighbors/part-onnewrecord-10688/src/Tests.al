codeunit 79871 "PNE Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Fire: Codeunit "PNE Fire";

    local procedure Seed(Hosts: Integer; Lines: Integer)
    var
        Hdr: Record "PNE Hdr";
        Line: Record "PNE Line";
        i: Integer;
    begin
        Fire.Arm(0);
        Hdr.DeleteAll();
        Line.DeleteAll();
        for i := 1 to Hosts do begin
            Hdr.Code := 'H' + Format(i);
            Hdr.Insert();
        end;
        if Lines = 1 then begin
            Line."Header Code" := 'H1';
            Line."Line No." := 10000;
            Line.Insert();
        end;
    end;

    [TryFunction]
    local procedure TryNext(var P: TestPage "PNE List")
    begin
        P.Next();
    end;

    [Test]
    procedure NextPastLast_FailingGet()
    var
        P: TestPage "PNE List";
    begin
        Seed(1, 1);
        P.OpenEdit();
        Fire.Arm(2);
        P.Next();
        P.Lines.HC.Value();
        P.Close();
    end;

    [Test]
    procedure OpenEmptyPart_Error()
    var
        P: TestPage "PNE List";
    begin
        Seed(1, 0);
        Fire.Arm(1);
        P.OpenEdit();
        P.Lines.HC.Value();
        P.Close();
    end;

    [Test]
    procedure OpenEmptyPart_FailingGet()
    var
        P: TestPage "PNE List";
    begin
        Seed(1, 0);
        Fire.Arm(2);
        P.OpenEdit();
        P.Lines.HC.Value();
        P.Close();
    end;

    [Test]
    procedure OpenEmptyPart_ErrorInfo()
    var
        P: TestPage "PNE List";
    begin
        Seed(1, 0);
        Fire.Arm(4);
        P.OpenEdit();
        P.Lines.HC.Value();
        P.Close();
    end;

    [Test]
    procedure NextToEmptyRow_Error()
    var
        P: TestPage "PNE List";
    begin
        Seed(2, 1);
        P.OpenEdit();
        Fire.Arm(1);
        P.Next();
        P.Lines.HC.Value();
        P.Close();
    end;

    [Test]
    procedure CardNoHost_Error()
    var
        P: TestPage "PNE Card";
    begin
        Seed(0, 0);
        Fire.Arm(1);
        P.OpenEdit();
        P.Lines.HC.Value();
        P.Close();
    end;

    [Test]
    procedure ErrorsGoneAfterHostStep()
    var
        P: TestPage "PNE List";
    begin
        Seed(2, 0);
        Fire.Arm(1);
        P.OpenEdit();
        P.First();
        Fire.Arm(0);
        P.Next();
        if P.ValidationErrorCount() + P.Lines.ValidationErrorCount() > 4 then
            Error('kept');
        P.Close();
    end;

    [Test]
    procedure CountsAfterOpen_Error()
    var
        P: TestPage "PNE List";
    begin
        Seed(1, 0);
        Fire.Arm(1);
        P.OpenEdit();
        Error('next=done last=<%1> vc=%2/%3 part=%4', GetLastErrorText(), P.ValidationErrorCount(), P.Lines.ValidationErrorCount(), P.Lines.HC.Value());
        P.Close();
    end;

    [Test]
    procedure NoRaise()
    var
        P: TestPage "PNE List";
    begin
        Seed(1, 0);
        Fire.Arm(0);
        P.OpenEdit();
        Error('next=done last=<%1> vc=%2/%3 part=%4', GetLastErrorText(), P.ValidationErrorCount(), P.Lines.ValidationErrorCount(), P.Lines.HC.Value());
        P.Close();
    end;

    [Test]
    procedure NextPastLast_Error_ListNewLine()
    var
        P: TestPage "PNE List";
    begin
        Seed(1, 1);
        P.OpenEdit();
        Fire.Arm(1);
        P.Next();
        Error('next=done last=<%1> vc=%2/%3 part=%4', GetLastErrorText(), P.ValidationErrorCount(), P.Lines.ValidationErrorCount(), P.Lines.HC.Value());
        P.Close();
    end;

    [Test]
    procedure ListNoRows_Error_Open()
    var
        P: TestPage "PNE List";
    begin
        Seed(0, 0);
        Fire.Arm(1);
        P.OpenEdit();
        Error('next=done last=<%1> vc=%2/%3 part=%4', GetLastErrorText(), P.ValidationErrorCount(), P.Lines.ValidationErrorCount(), P.Lines.HC.Value());
        P.Close();
    end;

    [Test]
    procedure OpenEmptyPart_FieldError()
    var
        P: TestPage "PNE List";
    begin
        Seed(1, 0);
        Fire.Arm(3);
        P.OpenEdit();
        Error('next=done last=<%1> vc=%2/%3 part=%4', GetLastErrorText(), P.ValidationErrorCount(), P.Lines.ValidationErrorCount(), P.Lines.HC.Value());
        P.Close();
    end;

    [Test]
    procedure NextToEmptyRow_FieldError()
    var
        P: TestPage "PNE List";
    begin
        Seed(2, 1);
        P.OpenEdit();
        Fire.Arm(3);
        if not TryNext(P) then;
        Error('next=done last=<%1> vc=%2/%3 part=%4', GetLastErrorText(), P.ValidationErrorCount(), P.Lines.ValidationErrorCount(), P.Lines.HC.Value());
        P.Close();
    end;

    [Test]
    procedure DocumentHost_Error()
    var
        P: TestPage "PNE Document";
    begin
        Seed(1, 0);
        Fire.Arm(1);
        P.OpenEdit();
        Error('next=done last=<%1> vc=%2/%3 part=%4', GetLastErrorText(), P.ValidationErrorCount(), P.Lines.ValidationErrorCount(), P.Lines.HC.Value());
        P.Close();
    end;

    [Test]
    procedure ExtendedPart_Error()
    var
        P: TestPage "PNE Ext List";
    begin
        Seed(1, 0);
        Fire.Arm(1);
        P.OpenEdit();
        Error('next=done last=<%1> vc=%2/%3 part=%4', GetLastErrorText(), P.ValidationErrorCount(), P.Lines.ValidationErrorCount(), P.Lines.HC.Value());
        P.Close();
    end;

    [Test]
    procedure TwoFieldLink_Error()
    var
        P: TestPage "PNE Two Link List";
    begin
        Seed(1, 0);
        Fire.Arm(1);
        P.OpenEdit();
        Error('next=done last=<%1> vc=%2/%3 part=%4', GetLastErrorText(), P.ValidationErrorCount(), P.Lines.ValidationErrorCount(), P.Lines.HC.Value());
        P.Close();
    end;

    [Test]
    procedure ViewModeHost_Error()
    var
        P: TestPage "PNE List";
    begin
        Seed(1, 0);
        Fire.Arm(1);
        P.OpenView();
        P.Lines.HC.Value();
        P.Close();
    end;

    [Test]
    procedure PartNew_Error()
    var
        P: TestPage "PNE List";
    begin
        Seed(1, 1);
        P.OpenEdit();
        Fire.Arm(1);
        P.Lines.New();
        P.Lines.HC.Value();
        P.Close();
    end;

    [Test]
    procedure PartNew_FailingGet()
    var
        P: TestPage "PNE List";
    begin
        Seed(1, 1);
        P.OpenEdit();
        Fire.Arm(2);
        P.Lines.New();
        P.Lines.HC.Value();
        P.Close();
    end;

    [Test]
    procedure GetValidationError_Refused()
    var
        P: TestPage "PNE List";
    begin
        Seed(1, 0);
        Fire.Arm(1);
        P.OpenEdit();
        Error('text=%1', P.GetValidationError(1));
        P.Close();
    end;

    [Test]
    procedure PartNew_ErrorInfo()
    var
        P: TestPage "PNE List";
    begin
        Seed(1, 1);
        P.OpenEdit();
        Fire.Arm(4);
        P.Lines.New();
        P.Lines.HC.Value();
        P.Close();
    end;
}
