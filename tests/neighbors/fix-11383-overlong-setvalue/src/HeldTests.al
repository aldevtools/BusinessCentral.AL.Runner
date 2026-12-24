codeunit 78625 "NB OVH Tests"
{
    // Each test is one cell of corpus pull request 2633 (codeunits "LT OVH Row Tests", "LT OVH Part Tests", "LT OVH Shape Tests",
    // "LT OVH Modal Tests"); the comment names it.
    Subtype = Test;

    var
        Log: Codeunit "NB OVH Log";

    internal procedure Seed()
    var
        Row: Record "NB OVH Row";
        Head: Record "NB OVH Head";
        I: Integer;
    begin
        Row.DeleteAll();
        Head.DeleteAll();
        Head."No." := 'H1';
        Head.Insert();
        Head."No." := 'H2';
        Head.Insert();
        for I := 1 to 4 do begin
            Row."No." := 'K' + Format(I);
            Row.Doc := 'H1';
            Row.Insert();
        end;
        Commit();
    end;

    internal procedure Db(No: Code[10]): Text
    var
        Row: Record "NB OVH Row";
    begin
        if not Row.Get(No) then
            exit('norow');
        exit('[' + Row.Plain + Row.Other + Row.Trig + Row.Shrt + ']');
    end;

    internal procedure Ended(Step: Text): Text
    var
        T: Text;
        Part: Text;
    begin
        T := GetLastErrorText();
        case true of
            T.Contains('Only numeric characters'):
                Part := 'numeric';
            T.Contains('Value: abcdefghijkl'):
                Part := 'abcdefghijkl';
            T.Contains('Value: ABCDEFGHIJKL'):
                Part := 'ABCDEFGHIJKL';
            T.Contains('Value: mnopqrstuvwx'):
                Part := 'mnopqrstuvwx';
            T.Contains('The length of the string is'):
                Part := 'length';
        end;
        exit(Step + '=' + GetLastErrorCode() + ':' + Part + ' ');
    end;

    internal procedure Is(Actual: Text; Expected: Text)
    begin
        if Actual <> Expected then
            Error('expected <%1> got <%2>', Expected, Actual);
    end;

    // A_ValidLong_NextNext
    [Test]
    procedure Served_Row_NextNext()
    var
        P: TestPage "NB OVH Card";
        T: Text;
    begin
        Seed();
        P.OpenEdit(); P.GoToKey('K2');
        Log.Take();
        P.Other.SetValue('oth');
        P.Plain.SetValue('abcdefghijkl');
        T += Format(P.Next()) + ' ';
        T += Format(P.Next()) + ' ';
        T += P."No.".Value() + '|' + P.Plain.Value() + '|' + P.Other.Value() + ' ';
        P.Close();
        T += Db('K2');
        Is(T, 'No No K2|abcdefghijkl|oth []');
    end;

    // A_ValidLong_TrigTrig
    [Test]
    procedure Served_Row_Trig()
    var
        P: TestPage "NB OVH Card";
        T: Text;
    begin
        Seed();
        P.OpenEdit(); P.GoToKey('K2');
        Log.Take();
        P.Other.SetValue('oth');
        P.Plain.SetValue('abcdefghijkl');
        asserterror P.Trig.SetValue('ok'); T += Ended('t');
        asserterror P.Trig.SetValue('ok'); T += Ended('t');
        T += P."No.".Value() + '|' + P.Plain.Value() + '|' + P.Other.Value() + ' ';
        P.Close();
        T += Db('K2');
        Is(T, 't=TestValidation:abcdefghijkl t=TestValidation:abcdefghijkl K2|abcdefghijkl|oth []');
    end;

    // B_FindFirst
    [Test]
    procedure Served_Row_FindFirst()
    var
        P: TestPage "NB OVH Card";
        T: Text;
    begin
        Seed();
        P.OpenEdit(); P.GoToKey('K2');
        Log.Take();
        P.Plain.SetValue('abcdefghijkl');
        T += Format(P.FindFirstField("No.", 'K3')) + ' ';
        T += P."No.".Value() + '|' + P.Plain.Value() + '|' + P.Other.Value() + ' ';
        P.Close();
        T += Db('K2');
        Is(T, 'No K2|abcdefghijkl| []');
    end;

    // B_ValidLong_SetFilter
    [Test]
    procedure Served_Row_SetFilter()
    var
        P: TestPage "NB OVH Card";
        T: Text;
    begin
        Seed();
        P.OpenEdit(); P.GoToKey('K2');
        Log.Take();
        P.Other.SetValue('oth');
        P.Plain.SetValue('abcdefghijkl');
        P.Filter.SetFilter("No.", 'K3');
        T += P."No.".Value() + '|' + P.Plain.Value() + '|' + P.Other.Value() + ' ';
        P.Close();
        T += Db('K2');
        Is(T, 'K2|abcdefghijkl|oth []');
    end;

    // B_Lookup
    [Test]
    procedure Served_Row_Lookup()
    var
        P: TestPage "NB OVH Card";
        T: Text;
    begin
        Seed();
        P.OpenEdit(); P.GoToKey('K2');
        Log.Take();
        P.Plain.SetValue('abcdefghijkl');
        asserterror P.Look.Lookup(); T += Ended('k');
        asserterror P.Close(); T += Ended('c');
        P.Close();
        T += Db('K2');
        Is(T, 'k=TestWrapped:StringLengthExceeded:abcdefghijkl c=TestWrapped:abcdefghijkl []');
    end;

    // A_Close_Read
    [Test]
    procedure Served_Row_Close_Read()
    var
        P: TestPage "NB OVH Card";
        T: Text;
    begin
        Seed();
        P.OpenEdit(); P.GoToKey('K2');
        Log.Take();
        P.Other.SetValue('oth');
        P.Plain.SetValue('abcdefghijkl');
        asserterror P.Close(); T += Ended('c');
        T += P."No.".Value() + '|' + P.Plain.Value() + '|' + P.Other.Value() + ' ';
        P.Close();
        T += Db('K2');
        Is(T, 'c=TestWrapped:abcdefghijkl K2|abcdefghijkl|oth []');
    end;

    // D_Two_Rev_Close
    [Test]
    procedure Served_Two_Close()
    var
        P: TestPage "NB OVH Card";
        T: Text;
    begin
        Seed();
        P.OpenEdit(); P.GoToKey('K2');
        Log.Take();
        P.Other.SetValue('mnopqrstuvwx');
        P.Plain.SetValue('abcdefghijkl');
        asserterror P.Close(); T += Ended('c');
        P.Close();
        T += Db('K2');
        Is(T, 'c=TestWrapped:abcdefghijkl []');
    end;

    // D_Two_ShortFirst
    [Test]
    procedure Served_Two_ShortFirst()
    var
        P: TestPage "NB OVH Card";
        T: Text;
    begin
        Seed();
        P.OpenEdit(); P.GoToKey('K2');
        Log.Take();
        P.Plain.SetValue('abcdefghijkl');
        P.Other.SetValue('mnopqrstuvwx');
        P.Plain.SetValue('pl');
        asserterror P.Close(); T += Ended('c');
        P.Close();
        T += Db('K2');
        Is(T, 'c=TestWrapped:mnopqrstuvwx []');
    end;

    // F_Next
    [Test]
    procedure Served_Int_Next()
    var
        P: TestPage "NB OVH Card";
        T: Text;
    begin
        Seed();
        P.OpenEdit(); P.GoToKey('K2');
        Log.Take();
        P.Shrt.SetValue(12345);
        T += Format(P.Next()) + ' ';
        T += P.Shrt.Value() + ' ';
        P.Close();
        T += Db('K2');
        Is(T, 'No 12345 []');
    end;

    // E_Key_Close
    [Test]
    procedure Served_Key_Stored()
    var
        P: TestPage "NB OVH Card";
        T: Text;
    begin
        Seed();
        P.OpenEdit(); P.GoToKey('K2');
        Log.Take();
        P."No.".SetValue('abcdefghijkl');
        T += P."No.".Value() + '|' + P.Plain.Value() + '|' + P.Other.Value() + ' ';
        P.Close();
        T += Db('K2');
        Is(T, 'K2|| []');
    end;

    // E_Key_New
    [Test]
    procedure Served_Key_New()
    var
        P: TestPage "NB OVH Card";
        T: Text;
    begin
        Seed();
        P.OpenEdit(); P.New();
        Log.Take();
        P."No.".SetValue('abcdefghijkl');
        T += P."No.".Value() + '|' + P.Plain.Value() + '|' + P.Other.Value() + ' ';
        asserterror P.Close(); T += Ended('c');
        P.Close();
        T += Db('');
        Is(T, 'ABCDEFGHIJKL|| c=TestWrapped:ABCDEFGHIJKL norow');
    end;

    // E_Key_New_Other
    [Test]
    procedure Served_Key_New_Other()
    var
        P: TestPage "NB OVH Card";
        T: Text;
    begin
        Seed();
        P.OpenEdit(); P.New();
        Log.Take();
        P."No.".SetValue('abcdefghijkl');
        asserterror P.Other.SetValue('oth'); T += Ended('o');
        T += P."No.".Value() + '|' + P.Plain.Value() + '|' + P.Other.Value() + ' ';
        P.Close();
        T += Db('') + Log.Take();
        Is(T, 'o=TestValidation:ABCDEFGHIJKL ABCDEFGHIJKL||oth norow');
    end;

    // E_Numr_Dash
    [Test]
    procedure Served_Numeric_Dash()
    var
        P: TestPage "NB OVH Card";
        T: Text;
    begin
        Seed();
        P.OpenEdit(); P.GoToKey('K2');
        Log.Take();
        asserterror P.Numr.SetValue('12-34-56-789'); T += Ended('n');
        P.Close();
        Is(T, 'n=TestValidation:numeric ');
    end;

    // E_Numr_Space
    [Test]
    procedure Served_Numeric_Space()
    var
        P: TestPage "NB OVH Card";
        T: Text;
    begin
        Seed();
        P.OpenEdit(); P.GoToKey('K2');
        Log.Take();
        P.Numr.SetValue('123456 78901');
        T += P.Numr.Value() + ' ';
        asserterror P.Close(); T += Ended('c');
        P.Close();
        Is(T, '123456 78901 c=TestWrapped:length ');
    end;

    // E_Numr_Trail
    [Test]
    procedure Served_Numeric_Trail()
    var
        P: TestPage "NB OVH Card";
        T: Text;
    begin
        Seed();
        P.OpenEdit(); P.GoToKey('K2');
        Log.Take();
        P.Numr.SetValue('1234567890  ');
        T += P.Numr.Value() + ' ';
        P.Close();
        Is(T, '1234567890 ');
    end;

    // E_FlowFilter: not served, the field keeps the error at SetValue.
    [Test]
    procedure Main_FlowFilter()
    var
        P: TestPage "NB OVH Card";
        T: Text;
    begin
        Seed();
        P.OpenEdit();
        P.GoToKey('K2');
        asserterror P.FFlt.SetValue('abcdefghijkl');
        T := Ended('f');
        P.Close();
        Is(T, 'f=StringLengthExceeded:abcdefghijkl ');
    end;

    // E_Conf_Close
    [Test]
    procedure Served_Conf_Close()
    var
        P: TestPage "NB OVH Conf";
        T: Text;
    begin
        Seed();
        P.OpenEdit(); P.GoToKey('K2');
        Log.Take();
        P.Other.SetValue('oth');
        P.Plain.SetValue('abcdefghijkl');
        asserterror P.Close(); T += Ended('c');
        T += Db('K2');
        Is(T, 'c=TestWrapped:abcdefghijkl []');
    end;

    // E_Conf_No
    [Test]
    procedure Served_Conf_No()
    var
        P: TestPage "NB OVH Conf";
        T: Text;
    begin
        Seed();
        P.OpenEdit(); P.GoToKey('K2');
        Log.Take();
        P.Other.SetValue('oth');
        P.Plain.SetValue('abcdefghijkl');
        asserterror P.No().Invoke(); T += Ended('n');
        T += Db('K2');
        Is(T, 'n=TestWrapped:abcdefghijkl []');
    end;

    // E_Conf_Yes
    [Test]
    procedure Served_Conf_Yes()
    var
        P: TestPage "NB OVH Conf";
        T: Text;
    begin
        Seed();
        P.OpenEdit(); P.GoToKey('K2');
        Log.Take();
        P.Plain.SetValue('abcdefghijkl');
        P.Yes().Invoke();
        asserterror P.Close(); T += Ended('c');
        T += Db('K2');
        Is(T, 'c=TestWrapped:abcdefghijkl []');
    end;

    // E_Conf_Next
    [Test]
    procedure Served_Conf_Next()
    var
        P: TestPage "NB OVH Conf";
        T: Text;
    begin
        Seed();
        P.OpenEdit(); P.GoToKey('K2');
        Log.Take();
        P.Plain.SetValue('abcdefghijkl');
        T += Format(P.Next()) + ' ';
        T += P."No.".Value() + '|' + P.Plain.Value() + '|' + P.Other.Value() + ' ';
        P.Close();
        T += Db('K2');
        Is(T, 'Yes K3|| []');
    end;

    // C_Host_Next
    [Test]
    procedure Served_Part_HostNext()
    var
        P: TestPage "NB OVH Host";
        T: Text;
    begin
        Seed();
        P.OpenEdit(); P.GoToKey('H1'); P.Lines.GoToKey('K2'); P.LinB.GoToKey('K3');
        Log.Take();
        P.Lines.Plain.SetValue('abcdefghijkl');
        T += Format(P.Next()) + ' ';
        T += P."No.".Value() + '|' + P.Note.Value() + ' ' + P.Lines.Plain.Value() + ' ';
        P.Close();
        T += Db('K2');
        Is(T, 'Yes H2| abcdefghijkl []');
    end;

    // C_Host_First
    [Test]
    procedure Served_Part_HostFirst()
    var
        P: TestPage "NB OVH Host";
        T: Text;
    begin
        Seed();
        P.OpenEdit(); P.GoToKey('H1'); P.Lines.GoToKey('K2'); P.LinB.GoToKey('K3');
        Log.Take();
        P.Lines.Plain.SetValue('abcdefghijkl');
        T += Format(P.First()) + ' ';
        T += P."No.".Value() + '|' + P.Note.Value() + ' ' + P.Lines.Plain.Value() + ' ';
        asserterror P.Close(); T += Ended('c');
        P.Close();
        T += Db('K2');
        Is(T, 'Yes H1| abcdefghijkl c=TestWrapped:abcdefghijkl []');
    end;

    // C_Host_SetSet
    [Test]
    procedure Served_Part_HostSetSet()
    var
        P: TestPage "NB OVH Host";
        T: Text;
    begin
        Seed();
        P.OpenEdit(); P.GoToKey('H1'); P.Lines.GoToKey('K2'); P.LinB.GoToKey('K3');
        Log.Take();
        P.Lines.Plain.SetValue('abcdefghijkl');
        asserterror P.Note.SetValue('ok'); T += Ended('h');
        P.Note.SetValue('ok');
        T += P."No.".Value() + '|' + P.Note.Value() + ' ' + P.Lines.Plain.Value() + ' ';
        P.Close();
        T += Db('K2');
        Is(T, 'h=TestValidation:abcdefghijkl H1|ok abcdefghijkl []');
    end;

    // D_PartB_Valid
    [Test]
    procedure Served_Part_OtherPart()
    var
        P: TestPage "NB OVH Host";
        T: Text;
    begin
        Seed();
        P.OpenEdit(); P.GoToKey('H1'); P.Lines.GoToKey('K2'); P.LinB.GoToKey('K3');
        Log.Take();
        P.Lines.Plain.SetValue('abcdefghijkl');
        P.LinB.Other.SetValue('oth');
        P.Close();
        T += Db('K2');
        Is(T, '[]');
    end;

    // D_TwoPartsRev_Close
    [Test]
    procedure Served_Part_TwoReversed()
    var
        P: TestPage "NB OVH Host";
        T: Text;
    begin
        Seed();
        P.OpenEdit(); P.GoToKey('H1'); P.Lines.GoToKey('K2'); P.LinB.GoToKey('K3');
        Log.Take();
        P.LinB.Plain.SetValue('mnopqrstuvwx');
        P.Lines.Plain.SetValue('abcdefghijkl');
        P.Close();
        T += Db('K2');
        Is(T, '[]');
    end;

    // E_FlowField
    [Test]
    procedure Main_FlowField()
    var
        P: TestPage "NB OVH Card";
        T: Text;
    begin
        Seed();
        P.OpenEdit(); P.GoToKey('K2');
        Log.Take();
        asserterror P.Flow.SetValue('abcdefghijkl'); T += Ended('f');
        P.Close();
        Is(T, 'f=TestValidation:abcdefghijkl ');
    end;

    // E_NumrC_Trail
    [Test]
    procedure Main_NumericCode_Trail()
    var
        P: TestPage "NB OVH Card";
        T: Text;
    begin
        Seed();
        P.OpenEdit(); P.GoToKey('K2');
        Log.Take();
        P.NumrC.SetValue('1234567890  ');
        T += P.NumrC.Value() + ' ';
        P.Close();
        Is(T, '1234567890 ');
    end;

    // D_TwoParts_Close
    [Test]
    procedure Refused_TwoParts_Close()
    var
        P: TestPage "NB OVH Host";
        T: Text;
    begin
        Seed();
        P.OpenEdit(); P.GoToKey('H1'); P.Lines.GoToKey('K2'); P.LinB.GoToKey('K3');
        Log.Take();
        P.Lines.Plain.SetValue('abcdefghijkl');
        P.LinB.Plain.SetValue('mnopqrstuvwx');
        P.Close();
        Is(T, '');
    end;

    [Test]
    procedure Refused_PartOfFailedHost()
    var
        P: TestPage "NB OVH Host";
    begin
        Seed();
        P.OpenEdit(); P.GoToKey('H1');
        P.Note.SetValue('abcdefghijkl');
        P.Next();
        P.Lines.Plain.SetValue('x');
    end;

    [Test]
    procedure Refused_ValidSet_AfterFailedClose()
    var
        P: TestPage "NB OVH Card";
    begin
        Seed();
        P.OpenEdit(); P.GoToKey('K2');
        P.Plain.SetValue('abcdefghijkl');
        asserterror P.Close();
        P.Trig.SetValue('x');
    end;

    [Test]
    procedure Refused_Lookup_AfterFailedStep()
    var
        P: TestPage "NB OVH Card";
    begin
        Seed();
        P.OpenEdit(); P.GoToKey('K2');
        P.Plain.SetValue('abcdefghijkl');
        P.Next();
        P.Look.Lookup();
    end;

    // G_Card_OK
    [Test]
    [HandlerFunctions('H_Modal_OK')]
    procedure Served_Modal_OK()
    var
        Src: Record "NB OVH Row";
        Pg: Page "NB OVH Card";
    begin
        Seed();
        Src.Get('K2');
        Pg.SetRecord(Src);
        Is(Format(Pg.RunModal()), 'None');
        Is(Db('K2'), '[]');
    end;

    [ModalPageHandler]
    procedure H_Modal_OK(var P: TestPage "NB OVH Card")
    begin
        P.Other.SetValue('oth');
        P.Plain.SetValue('abcdefghijkl');
        P.OK().Invoke();
    end;

    // G_CardLookup_Cancel
    [Test]
    [HandlerFunctions('H_Modal_LookupCancel')]
    procedure Served_Modal_LookupCancel()
    var
        Src: Record "NB OVH Row";
        Pg: Page "NB OVH Card";
    begin
        Seed();
        Src.Get('K2');
        Pg.SetRecord(Src);
        Pg.LookupMode(true);
        Is(Format(Pg.RunModal()), 'LookupCancel');
        Is(Db('K2'), '[]');
    end;

    [ModalPageHandler]
    procedure H_Modal_LookupCancel(var P: TestPage "NB OVH Card")
    begin
        P.Other.SetValue('oth');
        P.Plain.SetValue('abcdefghijkl');
        P.Cancel().Invoke();
    end;

    // G_Conf_No
    [Test]
    [HandlerFunctions('H_Modal_Conf_No')]
    procedure Served_Modal_Conf_No()
    var
        Src: Record "NB OVH Row";
        Pg: Page "NB OVH Conf";
    begin
        Seed();
        Src.Get('K2');
        Pg.SetRecord(Src);
        Is(Format(Pg.RunModal()), 'No');
        Is(Db('K2'), '[]');
    end;

    [ModalPageHandler]
    procedure H_Modal_Conf_No(var P: TestPage "NB OVH Conf")
    begin
        P.Plain.SetValue('abcdefghijkl');
        asserterror P.No().Invoke();
    end;

    // G_Host_Part_OK
    [Test]
    [HandlerFunctions('H_Modal_Part_OK')]
    procedure Served_Modal_Part_OK()
    var
        Src: Record "NB OVH Head";
        Pg: Page "NB OVH Host";
    begin
        Seed();
        Src.Get('H1');
        Pg.SetRecord(Src);
        Is(Format(Pg.RunModal()), 'None');
        Is(Db('K2'), '[]');
    end;

    [ModalPageHandler]
    procedure H_Modal_Part_OK(var P: TestPage "NB OVH Host")
    begin
        P.Lines.GoToKey('K2');
        P.Lines.Plain.SetValue('abcdefghijkl');
        P.OK().Invoke();
    end;

    // Q_Rep_OK: not served, the request page keeps the error at SetValue.
    [Test]
    [HandlerFunctions('H_Request')]
    procedure Main_RequestPage_TableField()
    begin
        Seed();
        Report.Run(Report::"NB OVH Report");
    end;

    [RequestPageHandler]
    procedure H_Request(var P: TestRequestPage "NB OVH Report")
    begin
        asserterror P.Plain.SetValue('abcdefghijkl');
        Is(Ended('r'), 'r=TestValidation:abcdefghijkl ');
        P.Cancel().Invoke();
    end;

    // The blank line of an empty view is not measured: each entry below keeps main's error at SetValue.
    [Test]
    procedure Main_EmptyView_Key()
    var
        P: TestPage "NB OVH Lines";
    begin
        EmptyView();
        P.OpenEdit();
        asserterror P."No.".SetValue('abcdefghijkl');
        Is(Ended('k'), 'k=StringLengthExceeded:abcdefghijkl ');
        P.Close();
    end;

    [Test]
    procedure Main_EmptyView_Plain()
    var
        P: TestPage "NB OVH Lines";
    begin
        EmptyView();
        P.OpenEdit();
        asserterror P.Plain.SetValue('abcdefghijkl');
        Is(Ended('p'), 'p=TestValidation:abcdefghijkl ');
        P.Close();
    end;

    [Test]
    procedure Main_EmptyView_Numeric()
    var
        P: TestPage "NB OVH Card";
    begin
        EmptyView();
        P.OpenEdit();
        asserterror P.Numr.SetValue('abcdefghijkl');
        Is(Ended('n'), 'n=TestRowNotFound: ');
        P.Close();
    end;

    local procedure EmptyView()
    var
        Row: Record "NB OVH Row";
    begin
        Row.DeleteAll();
    end;
}
