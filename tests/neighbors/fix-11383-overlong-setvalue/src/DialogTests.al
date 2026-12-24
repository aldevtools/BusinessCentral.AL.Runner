codeunit 78627 "NB OVD Tests"
{
    // The steps of a test on a ConfirmationDialog: a step that leaves the row saves nothing, Yes and No save it.
    // The comment on each test names its measured cell (corpus PR 2633).
    Subtype = Test;

    var
        H: Codeunit "NB OVH Tests";

    local procedure Shown(var P: TestPage "NB OVH Conf"): Text
    begin
        exit(P."No.".Value() + '|' + P.Plain.Value() + '|' + P.Other.Value() + ' ');
    end;

    // K_Prev
    [Test]
    procedure Served_Conf_Prev()
    var
        P: TestPage "NB OVH Conf";
        T: Text;
    begin
        H.Seed();
        P.OpenEdit(); P.GoToKey('K2');
        P.Other.SetValue('oth');
        P.Plain.SetValue('abcdefghijkl');
        T += Format(P.Previous()) + ' ';
        T += Shown(P);
        P.Close();
        T += H.Db('K2');
        H.Is(T, 'Yes K1|| []');
    end;

    // K_First
    [Test]
    procedure Served_Conf_First()
    var
        P: TestPage "NB OVH Conf";
        T: Text;
    begin
        H.Seed();
        P.OpenEdit(); P.GoToKey('K2');
        P.Other.SetValue('oth');
        P.Plain.SetValue('abcdefghijkl');
        T += Format(P.First()) + ' ';
        T += Shown(P);
        P.Close();
        T += H.Db('K2');
        H.Is(T, 'Yes K1|| []');
    end;

    // K_GoToSame
    [Test]
    procedure Served_Conf_GoToSame()
    var
        P: TestPage "NB OVH Conf";
        T: Text;
    begin
        H.Seed();
        P.OpenEdit(); P.GoToKey('K2');
        P.Other.SetValue('oth');
        P.Plain.SetValue('abcdefghijkl');
        T += Format(P.GoToKey('K2')) + ' ';
        T += Shown(P);
        P.Close();
        T += H.Db('K2');
        H.Is(T, 'Yes K2|| []');
    end;

    // K_GoToMiss
    [Test]
    procedure Served_Conf_GoToMiss()
    var
        P: TestPage "NB OVH Conf";
        T: Text;
    begin
        H.Seed();
        P.OpenEdit(); P.GoToKey('K2');
        P.Other.SetValue('oth');
        P.Plain.SetValue('abcdefghijkl');
        T += Format(P.GoToKey('ZZ')) + ' ';
        T += Shown(P);
        P.Close();
        T += H.Db('K2');
        H.Is(T, 'No K2|| []');
    end;

    // K_FindFirst
    [Test]
    procedure Served_Conf_FindFirst()
    var
        P: TestPage "NB OVH Conf";
        T: Text;
    begin
        H.Seed();
        P.OpenEdit(); P.GoToKey('K2');
        P.Other.SetValue('oth');
        P.Plain.SetValue('abcdefghijkl');
        T += Format(P.FindFirstField("No.", 'K3')) + ' ';
        T += Shown(P);
        P.Close();
        T += H.Db('K2');
        H.Is(T, 'Yes K3|| []');
    end;

    // K_FindNextMiss
    [Test]
    procedure Served_Conf_FindNextMiss()
    var
        P: TestPage "NB OVH Conf";
        T: Text;
    begin
        H.Seed();
        P.OpenEdit(); P.GoToKey('K2');
        P.Other.SetValue('oth');
        P.Plain.SetValue('abcdefghijkl');
        T += Format(P.FindNextField("No.", 'ZZ')) + ' ';
        T += Shown(P);
        P.Close();
        T += H.Db('K2');
        H.Is(T, 'No K2|| []');
    end;

    // K_SetFilter
    [Test]
    procedure Served_Conf_SetFilter()
    var
        P: TestPage "NB OVH Conf";
        T: Text;
    begin
        H.Seed();
        P.OpenEdit(); P.GoToKey('K2');
        P.Other.SetValue('oth');
        P.Plain.SetValue('abcdefghijkl');
        P.Filter.SetFilter("No.", 'K3');
        T += Shown(P);
        P.Close();
        T += H.Db('K2');
        H.Is(T, 'K3|| []');
    end;

    // K_Key
    [Test]
    procedure Served_Conf_SetCurrentKey()
    var
        P: TestPage "NB OVH Conf";
        T: Text;
    begin
        H.Seed();
        P.OpenEdit(); P.GoToKey('K2');
        P.Other.SetValue('oth');
        P.Plain.SetValue('abcdefghijkl');
        P.Filter.SetCurrentKey("No.");
        T += Shown(P);
        P.Close();
        T += H.Db('K2');
        H.Is(T, 'K1|| []');
    end;

    // K_Asc
    [Test]
    procedure Served_Conf_Ascending()
    var
        P: TestPage "NB OVH Conf";
        T: Text;
    begin
        H.Seed();
        P.OpenEdit(); P.GoToKey('K2');
        P.Other.SetValue('oth');
        P.Plain.SetValue('abcdefghijkl');
        P.Filter.Ascending(false);
        T += Shown(P);
        P.Close();
        T += H.Db('K2');
        H.Is(T, 'K4|| []');
    end;

    // K_New
    [Test]
    procedure Served_Conf_New()
    var
        P: TestPage "NB OVH Conf";
        T: Text;
    begin
        H.Seed();
        P.OpenEdit(); P.GoToKey('K2');
        P.Other.SetValue('oth');
        P.Plain.SetValue('abcdefghijkl');
        asserterror P.New(); T += H.Ended('n');
        asserterror P.Close(); T += H.Ended('c');
        T += H.Db('K2');
        H.Is(T, 'n=StringLengthExceeded:abcdefghijkl c=TestPageNotOpened: []');
    end;

    // K_Last_Next
    [Test]
    procedure Served_Conf_Last_Next()
    var
        P: TestPage "NB OVH Conf";
        T: Text;
    begin
        H.Seed();
        P.OpenEdit(); P.GoToKey('K4');
        P.Other.SetValue('oth');
        P.Plain.SetValue('abcdefghijkl');
        T += Format(P.Next()) + ' ';
        T += Shown(P);
        asserterror P.Close(); T += H.Ended('c');
        T += H.Db('K4');
        H.Is(T, 'No K4|abcdefghijkl|oth c=TestWrapped:abcdefghijkl []');
    end;

    // K_First_Prev
    [Test]
    procedure Served_Conf_First_Prev()
    var
        P: TestPage "NB OVH Conf";
        T: Text;
    begin
        H.Seed();
        P.OpenEdit(); P.GoToKey('K1');
        P.Other.SetValue('oth');
        P.Plain.SetValue('abcdefghijkl');
        T += Format(P.Previous()) + ' ';
        T += Shown(P);
        asserterror P.Close(); T += H.Ended('c');
        T += H.Db('K1');
        H.Is(T, 'No K1|abcdefghijkl|oth c=TestWrapped:abcdefghijkl []');
    end;

    // K_Trig
    [Test]
    procedure Served_Conf_Trig()
    var
        P: TestPage "NB OVH Conf";
        T: Text;
    begin
        H.Seed();
        P.OpenEdit(); P.GoToKey('K2');
        P.Other.SetValue('oth');
        P.Plain.SetValue('abcdefghijkl');
        asserterror P.Trig.SetValue('trg'); T += H.Ended('t');
        T += Shown(P);
        asserterror P.Close(); T += H.Ended('c');
        T += H.Db('K2');
        H.Is(T, 't=TestValidation:abcdefghijkl K2|abcdefghijkl|oth c=TestWrapped:abcdefghijkl []');
    end;

    // V_Next
    [Test]
    procedure Served_Conf_Valid_Next()
    var
        P: TestPage "NB OVH Conf";
        T: Text;
    begin
        H.Seed();
        P.OpenEdit(); P.GoToKey('K2');
        P.Other.SetValue('oth');
        T += Format(P.Next()) + ' ';
        T += Shown(P);
        P.Close();
        T += H.Db('K2');
        H.Is(T, 'Yes K3|| []');
    end;

    // V_New
    [Test]
    procedure Served_Conf_Valid_New()
    var
        P: TestPage "NB OVH Conf";
        T: Text;
    begin
        H.Seed();
        P.OpenEdit(); P.GoToKey('K2');
        P.Other.SetValue('oth');
        P.New();
        T += Shown(P);
        P.Close();
        T += H.Db('K2');
        H.Is(T, '|| []');
    end;

    // V_Key
    [Test]
    procedure Served_Conf_Valid_SetCurrentKey()
    var
        P: TestPage "NB OVH Conf";
        T: Text;
    begin
        H.Seed();
        P.OpenEdit(); P.GoToKey('K2');
        P.Other.SetValue('oth');
        P.Filter.SetCurrentKey("No.");
        T += Shown(P);
        P.Close();
        T += H.Db('K2');
        H.Is(T, 'K1|| []');
    end;

    // V_Last_Next_Yes
    [Test]
    procedure Served_Conf_Valid_LastNext_Yes()
    var
        P: TestPage "NB OVH Conf";
        T: Text;
    begin
        H.Seed();
        P.OpenEdit(); P.GoToKey('K4');
        P.Other.SetValue('oth');
        T += Format(P.Next()) + ' ';
        P.Yes().Invoke();
        T += H.Db('K4');
        H.Is(T, 'No [oth]');
    end;

    // V_Next_Yes
    [Test]
    procedure Served_Conf_Valid_Next_Yes()
    var
        P: TestPage "NB OVH Conf";
        T: Text;
    begin
        H.Seed();
        P.OpenEdit(); P.GoToKey('K2');
        P.Other.SetValue('oth');
        T += Format(P.Next()) + ' ';
        P.Yes().Invoke();
        T += H.Db('K2');
        H.Is(T, 'Yes []');
    end;

    // V_Yes
    [Test]
    procedure Main_Conf_Valid_Yes()
    var
        P: TestPage "NB OVH Conf";
        T: Text;
    begin
        H.Seed();
        P.OpenEdit(); P.GoToKey('K2');
        P.Other.SetValue('oth');
        P.Yes().Invoke();
        T += H.Db('K2');
        H.Is(T, '[oth]');
    end;

    // V_No
    [Test]
    procedure Main_Conf_Valid_No()
    var
        P: TestPage "NB OVH Conf";
        T: Text;
    begin
        H.Seed();
        P.OpenEdit(); P.GoToKey('K2');
        P.Other.SetValue('oth');
        P.No().Invoke();
        T += H.Db('K2');
        H.Is(T, '[oth]');
    end;

    // no cell: nothing to save
    [Test]
    procedure Main_Conf_SameValue_Next()
    var
        P: TestPage "NB OVH Conf";
        T: Text;
    begin
        H.Seed();
        P.OpenEdit(); P.GoToKey('K2');
        P.Other.SetValue('');
        T += Format(P.Next()) + ' ';
        T += Shown(P);
        P.Close();
        T += H.Db('K2');
        H.Is(T, 'Yes K3|| []');
    end;

    // V_New_Next
    [Test]
    procedure Served_ConfNew_Next()
    var
        P: TestPage "NB OVH Conf";
        T: Text;
    begin
        H.Seed();
        P.OpenEdit(); P.GoToKey('K2');
        P.New(); P."No.".SetValue('N1');
        P.Other.SetValue('oth');
        T += Format(P.Next()) + ' ';
        T += Shown(P);
        P.Close();
        T += H.Db('N1');
        H.Is(T, 'Yes K1|| norow');
    end;

    // V_New_Prev
    [Test]
    procedure Served_ConfNew_Prev()
    var
        P: TestPage "NB OVH Conf";
        T: Text;
    begin
        H.Seed();
        P.OpenEdit(); P.GoToKey('K2');
        P.New(); P."No.".SetValue('N1');
        P.Other.SetValue('oth');
        T += Format(P.Previous()) + ' ';
        T += Shown(P);
        P.Close();
        T += H.Db('N1');
        H.Is(T, 'No N1||oth norow');
    end;

    // V_U_K2_Next
    [Test]
    procedure Served_ConfNew_Untouched_Next()
    var
        P: TestPage "NB OVH Conf";
        T: Text;
    begin
        H.Seed();
        P.OpenEdit(); P.GoToKey('K2'); P.New();
        T += Format(P.Next()) + ' ';
        T += Shown(P);
        P.Close();
        T += H.Db('N1');
        H.Is(T, 'Yes K1|| norow');
    end;

    // V_U_Open_Next
    [Test]
    procedure Served_ConfOpenNew_Untouched_Next()
    var
        P: TestPage "NB OVH Conf";
        T: Text;
    begin
        H.Seed();
        P.OpenNew();
        T += Format(P.Next()) + ' ';
        T += Shown(P);
        P.Close();
        T += H.Db('N1');
        H.Is(T, 'Yes K2|| norow');
    end;

    // V_U_Open_Prev
    [Test]
    procedure Served_ConfOpenNew_Untouched_Prev()
    var
        P: TestPage "NB OVH Conf";
        T: Text;
    begin
        H.Seed();
        P.OpenNew();
        T += Format(P.Previous()) + ' ';
        T += Shown(P);
        P.Close();
        T += H.Db('N1');
        H.Is(T, 'No K1|| norow');
    end;

    // V_New_First
    [Test]
    procedure Served_ConfNew_First()
    var
        P: TestPage "NB OVH Conf";
        T: Text;
    begin
        H.Seed();
        P.OpenEdit(); P.GoToKey('K2');
        P.New(); P."No.".SetValue('N1');
        P.Other.SetValue('oth');
        T += Format(P.First()) + ' ';
        T += Shown(P);
        P.Close();
        T += H.Db('N1');
        H.Is(T, 'Yes K1|| norow');
    end;

    // V_New_New
    [Test]
    procedure Served_ConfNew_New()
    var
        P: TestPage "NB OVH Conf";
        T: Text;
    begin
        H.Seed();
        P.OpenEdit(); P.GoToKey('K2');
        P.New(); P."No.".SetValue('N1');
        P.Other.SetValue('oth');
        P.New();
        T += Shown(P);
        P.Close();
        T += H.Db('N1');
        H.Is(T, '|| norow');
    end;

    // V_New_Flt
    [Test]
    procedure Served_ConfNew_SetFilter()
    var
        P: TestPage "NB OVH Conf";
        T: Text;
    begin
        H.Seed();
        P.OpenEdit(); P.GoToKey('K2');
        P.New(); P."No.".SetValue('N1');
        P.Other.SetValue('oth');
        P.Filter.SetFilter("No.", 'K3');
        T += Shown(P);
        P.Close();
        T += H.Db('N1');
        H.Is(T, 'K3|| norow');
    end;

    // V_New_Yes
    [Test]
    procedure Main_ConfNew_Yes()
    var
        P: TestPage "NB OVH Conf";
        T: Text;
    begin
        H.Seed();
        P.OpenEdit(); P.GoToKey('K2');
        P.New(); P."No.".SetValue('N1');
        P.Other.SetValue('oth');
        P.Yes().Invoke();
        T += H.Db('N1');
        H.Is(T, '[oth]');
    end;

    // K_New_New
    [Test]
    procedure Served_ConfNew_Held_New()
    var
        P: TestPage "NB OVH Conf";
        T: Text;
    begin
        H.Seed();
        P.OpenEdit(); P.GoToKey('K2');
        P.New(); P."No.".SetValue('N1');
        P.Plain.SetValue('abcdefghijkl');
        P.New();
        T += Shown(P);
        P.Close();
        T += H.Db('N1');
        H.Is(T, '|| norow');
    end;

    // K_New_Next
    [Test]
    procedure Served_ConfNew_Held_Next()
    var
        P: TestPage "NB OVH Conf";
        T: Text;
    begin
        H.Seed();
        P.OpenEdit(); P.GoToKey('K2');
        P.New(); P."No.".SetValue('N1');
        P.Plain.SetValue('abcdefghijkl');
        T += Format(P.Next()) + ' ';
        T += Shown(P);
        P.Close();
        T += H.Db('N1');
        H.Is(T, 'Yes K1|| norow');
    end;

    // M_V_Next_Yes
    [Test]
    [HandlerFunctions('H_NextYes')]
    procedure Served_Modal_Conf_Next_Yes()
    var
        Row: Record "NB OVH Row";
    begin
        H.Seed();
        Row.Get('K2');
        H.Is(Format(Page.RunModal(Page::"NB OVH Conf", Row)) + ' ' + H.Db('K2'), 'Yes []');
    end;

    [ModalPageHandler]
    procedure H_NextYes(var P: TestPage "NB OVH Conf")
    begin
        P.Other.SetValue('oth');
        H.Is(Format(P.Next()), 'Yes');
        P.Yes().Invoke();
    end;

    // A Card saves the row it leaves (no dialog)
    [Test]
    procedure Main_Card_Valid_Next()
    var
        P: TestPage "NB OVH Card";
    begin
        H.Seed();
        P.OpenEdit(); P.GoToKey('K2');
        P.Other.SetValue('oth');
        H.Is(Format(P.Next()), 'Yes');
        P.Close();
        H.Is(H.Db('K2'), '[oth]');
    end;
}
