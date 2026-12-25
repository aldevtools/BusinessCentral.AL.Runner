codeunit 78980 "NBZ Row Gone LV"
{
    // The page: a list opened to view.
    Subtype = Test;
    TestPermissions = Disabled;

    /// Stands on row At, deletes it (NewKey empty), renames it to NewKey or leaves it (NewKey = At), makes the call, and reads the answer or the error, the row the page shows
    /// and the row triggers that ran.
    local procedure Cell(Codes: Text; At: Text; NewKey: Text; Method: Text; Target: Text; Used: Boolean; Expected: Text)
    var
        Row: Record "NBZ Row";
        Data: Codeunit "NBZ Row Gone Data";
        Log: Codeunit "NBZ Log";
        P: TestPage "NBZ List";
        Ret: Text;
        Got: Text;
    begin
        Data.Rows(Codes);
        P.OpenView();
        P.GoToKey(At);
        Data.Remove(Row, At, NewKey);
        Log.Reset();
        if Method = 'Rec' then
            Row."Code" := CopyStr(Target, 1, 10);
        if Used then
            case Method of
                'First':
                    Ret := Format(P.FindFirstField(P.Descr, Target));
                'Next':
                    Ret := Format(P.FindNextField(P.Descr, Target));
                'Prev':
                    Ret := Format(P.FindPreviousField(P.Descr, Target));
                'Key':
                    Ret := Format(P.GoToKey(Target));
                'Rec':
                    Ret := Format(P.GoToRecord(Row));
                'Int':
                    Ret := Format(P.GoToKey(5));
            end
        else begin
            asserterror
            begin
                case Method of
                    'First':
                        P.FindFirstField(P.Descr, Target);
                    'Next':
                        P.FindNextField(P.Descr, Target);
                    'Prev':
                        P.FindPreviousField(P.Descr, Target);
                    'Key':
                        P.GoToKey(Target);
                    'Rec':
                        P.GoToRecord(Row);
                    'Int':
                        P.GoToKey(5);
                end;
                Error('noerr');
            end;
            Ret := GetLastErrorText() + '/' + GetLastErrorCode();
        end;
        Got := StrSubstNo('%1|%2|%3|%4', Ret, P."Code".Value(), P.Descr.Value(), Log.Get());
        if Got <> Expected then
            Error('%1', Got);
    end;

    [Test]
    procedure FindFirst_Deleted_First_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'A', '', 'First', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindFirst_Deleted_First_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'A', '', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|A|a|');
    end;

    [Test]
    procedure FindFirst_Deleted_Mid_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'B', '', 'First', 'z', true, 'No|B|b|');
    end;

    [Test]
    procedure FindFirst_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|B|b|');
    end;

    [Test]
    procedure FindFirst_Deleted_Last_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'D', '', 'First', 'z', true, 'No|D|d|');
    end;

    [Test]
    procedure FindFirst_Deleted_Last_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'D', '', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;

    [Test]
    procedure FindFirst_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'First', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindFirst_Deleted_Only_NoSuchRow_Stmt()
    begin
        Cell('A', 'A', '', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|A|a|');
    end;

    [Test]
    procedure FindFirst_Own_Deleted_Mid_Used()
    begin
        Cell('A,B,C,D', 'B', '', 'First', 'b', true, 'Yes|B|b|');
    end;

    [Test]
    procedure FindFirst_Own_Deleted_Mid_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'First', 'b', false, 'noerr/Dialog|B|b|');
    end;

    [Test]
    procedure FindFirst_Renamed_First_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'A', 'X', 'First', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindFirst_Renamed_Mid_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'B', 'X', 'First', 'z', true, 'No|B|b|');
    end;

    [Test]
    procedure FindFirst_Renamed_Last_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'D', 'X', 'First', 'z', true, 'No|D|d|');
    end;

    [Test]
    procedure FindFirst_Renamed_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', 'X', 'First', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindNext_Deleted_First_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'A', '', 'Next', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindNext_Deleted_First_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'A', '', 'Next', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|A|a|');
    end;

    [Test]
    procedure FindNext_Deleted_Mid_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'B', '', 'Next', 'z', true, 'No|B|b|');
    end;

    [Test]
    procedure FindNext_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Next', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|B|b|');
    end;

    [Test]
    procedure FindNext_Deleted_Last_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'D', '', 'Next', 'z', true, 'No|D|d|');
    end;

    [Test]
    procedure FindNext_Deleted_Last_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'D', '', 'Next', 'z', false, 'noerr/Dialog|D|d|');
    end;

    [Test]
    procedure FindNext_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'Next', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindNext_Deleted_Only_NoSuchRow_Stmt()
    begin
        Cell('A', 'A', '', 'Next', 'z', false, 'noerr/Dialog|A|a|');
    end;

    [Test]
    procedure FindNext_Renamed_First_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'A', 'X', 'Next', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindNext_Renamed_Mid_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'B', 'X', 'Next', 'z', true, 'No|B|b|');
    end;

    [Test]
    procedure FindNext_Renamed_Last_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'D', 'X', 'Next', 'z', true, 'No|D|d|');
    end;

    [Test]
    procedure FindNext_Renamed_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', 'X', 'Next', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindPrev_Deleted_First_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'A', '', 'Prev', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindPrev_Deleted_First_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'A', '', 'Prev', 'z', false, 'noerr/Dialog|A|a|');
    end;

    [Test]
    procedure FindPrev_Deleted_Mid_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'B', '', 'Prev', 'z', true, 'No|B|b|');
    end;

    [Test]
    procedure FindPrev_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Prev', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|B|b|');
    end;

    [Test]
    procedure FindPrev_Deleted_Last_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'D', '', 'Prev', 'z', true, 'No|D|d|');
    end;

    [Test]
    procedure FindPrev_Deleted_Last_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'D', '', 'Prev', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;

    [Test]
    procedure FindPrev_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'Prev', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindPrev_Deleted_Only_NoSuchRow_Stmt()
    begin
        Cell('A', 'A', '', 'Prev', 'z', false, 'noerr/Dialog|A|a|');
    end;

    [Test]
    procedure FindPrev_Renamed_First_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'A', 'X', 'Prev', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindPrev_Renamed_Mid_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'B', 'X', 'Prev', 'z', true, 'No|B|b|');
    end;

    [Test]
    procedure FindPrev_Renamed_Last_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'D', 'X', 'Prev', 'z', true, 'No|D|d|');
    end;

    [Test]
    procedure FindPrev_Renamed_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', 'X', 'Prev', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure GoToKey_Deleted_First_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'A', '', 'Key', 'ZZ', true, 'No|A|a|');
    end;

    [Test]
    procedure GoToKey_Deleted_First_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'A', '', 'Key', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|A|a|');
    end;

    [Test]
    procedure GoToKey_Deleted_Mid_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'B', '', 'Key', 'ZZ', true, 'No|B|b|');
    end;

    [Test]
    procedure GoToKey_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Key', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|B|b|');
    end;

    [Test]
    procedure GoToKey_Deleted_Last_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'D', '', 'Key', 'ZZ', true, 'No|D|d|');
    end;

    [Test]
    procedure GoToKey_Deleted_Last_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'D', '', 'Key', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;

    [Test]
    procedure GoToKey_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'Key', 'ZZ', true, 'No|A|a|');
    end;

    [Test]
    procedure GoToKey_Deleted_Only_NoSuchRow_Stmt()
    begin
        Cell('A', 'A', '', 'Key', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|A|a|');
    end;

    [Test]
    procedure GoToKey_Own_Deleted_Mid_Used()
    begin
        Cell('A,B,C,D', 'B', '', 'Key', 'B', true, 'Yes|B|b|');
    end;

    [Test]
    procedure GoToKey_Own_Deleted_Mid_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Key', 'B', false, 'noerr/Dialog|B|b|');
    end;

    [Test]
    procedure GoToKey_Renamed_First_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'A', 'X', 'Key', 'ZZ', true, 'No|A|a|');
    end;

    [Test]
    procedure GoToKey_Renamed_Mid_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'B', 'X', 'Key', 'ZZ', true, 'No|B|b|');
    end;

    [Test]
    procedure GoToKey_Renamed_Last_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'D', 'X', 'Key', 'ZZ', true, 'No|D|d|');
    end;

    [Test]
    procedure GoToKey_Renamed_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', 'X', 'Key', 'ZZ', true, 'No|A|a|');
    end;

    [Test]
    procedure GoToRecord_Deleted_First_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'A', '', 'Rec', 'ZZ', true, 'No|A|a|');
    end;

    [Test]
    procedure GoToRecord_Deleted_First_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'A', '', 'Rec', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|A|a|');
    end;

    [Test]
    procedure GoToRecord_Deleted_Mid_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'B', '', 'Rec', 'ZZ', true, 'No|B|b|');
    end;

    [Test]
    procedure GoToRecord_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Rec', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|B|b|');
    end;

    [Test]
    procedure GoToRecord_Deleted_Last_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'D', '', 'Rec', 'ZZ', true, 'No|D|d|');
    end;

    [Test]
    procedure GoToRecord_Deleted_Last_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'D', '', 'Rec', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;

    [Test]
    procedure GoToRecord_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'Rec', 'ZZ', true, 'No|A|a|');
    end;

    [Test]
    procedure GoToRecord_Deleted_Only_NoSuchRow_Stmt()
    begin
        Cell('A', 'A', '', 'Rec', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|A|a|');
    end;

    [Test]
    procedure GoToRecord_Renamed_First_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'A', 'X', 'Rec', 'ZZ', true, 'No|A|a|');
    end;

    [Test]
    procedure GoToRecord_Renamed_Mid_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'B', 'X', 'Rec', 'ZZ', true, 'No|B|b|');
    end;

    [Test]
    procedure GoToRecord_Renamed_Last_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'D', 'X', 'Rec', 'ZZ', true, 'No|D|d|');
    end;

    [Test]
    procedure GoToRecord_Renamed_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', 'X', 'Rec', 'ZZ', true, 'No|A|a|');
    end;

    [Test]
    procedure GoToKey_Lowercase_Deleted_Mid_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Key', 'zz', false, 'The row does not exist on the TestPage./TestRowNotFound|B|b|');
    end;

    [Test]
    procedure GoToKey_Lowercase_Deleted_Only_Used()
    begin
        Cell('A', 'A', '', 'Key', 'zz', true, 'No|A|a|');
    end;

    [Test]
    procedure GoToKey_OwnLowercase_Deleted_Mid_Used()
    begin
        Cell('A,B,C,D', 'B', '', 'Key', 'b', true, 'No|B|b|');
    end;

    [Test]
    procedure GoToKey_OwnLowercase_Deleted_Mid_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Key', 'b', false, 'The row does not exist on the TestPage./TestRowNotFound|B|b|');
    end;

    [Test]
    procedure GoToKey_Integer_Deleted_Mid_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Int', '', false, 'The row does not exist on the TestPage./TestRowNotFound|B|b|');
    end;

    [Test]
    procedure GoToKey_Integer_Deleted_Only_Used()
    begin
        Cell('A', 'A', '', 'Int', '', true, 'No|A|a|');
    end;

    [Test]
    procedure GoToRecord_Own_Deleted_First_Used()
    begin
        Cell('A,B,C,D', 'A', '', 'Rec', 'A', true, 'Yes|A|a|');
    end;

    [Test]
    procedure GoToKey_Own_Deleted_First_Used()
    begin
        Cell('A,B,C,D', 'A', '', 'Key', 'A', true, 'Yes|A|a|');
    end;

    [Test]
    procedure FindFirst_Own_Deleted_First_Used()
    begin
        Cell('A,B,C,D', 'A', '', 'First', 'a', true, 'Yes|A|a|');
    end;

    [Test]
    procedure GoToRecord_Own_Renamed_First_Used()
    begin
        Cell('A,B,C,D', 'A', 'X', 'Rec', 'A', true, 'Yes|A|a|');
    end;

    [Test]
    procedure GoToKey_Own_Renamed_First_Used()
    begin
        Cell('A,B,C,D', 'A', 'X', 'Key', 'A', true, 'Yes|A|a|');
    end;

    [Test]
    procedure FindFirst_Own_Renamed_First_Used()
    begin
        Cell('A,B,C,D', 'A', 'X', 'First', 'a', true, 'Yes|A|a|');
    end;

    [Test]
    procedure GoToRecord_Own_Deleted_Mid_Used()
    begin
        Cell('A,B,C,D', 'B', '', 'Rec', 'B', true, 'Yes|B|b|');
    end;

    [Test]
    procedure GoToRecord_Own_Deleted_Last_Used()
    begin
        Cell('A,B,C,D', 'D', '', 'Rec', 'D', true, 'Yes|D|d|');
    end;

    [Test]
    procedure GoToKey_Own_Deleted_Last_Used()
    begin
        Cell('A,B,C,D', 'D', '', 'Key', 'D', true, 'Yes|D|d|');
    end;

    [Test]
    procedure FindFirst_Own_Deleted_Last_Used()
    begin
        Cell('A,B,C,D', 'D', '', 'First', 'd', true, 'Yes|D|d|');
    end;

    [Test]
    procedure GoToRecord_Own_Renamed_Last_Used()
    begin
        Cell('A,B,C,D', 'D', 'X', 'Rec', 'D', true, 'Yes|D|d|');
    end;

    [Test]
    procedure GoToKey_Own_Renamed_Last_Used()
    begin
        Cell('A,B,C,D', 'D', 'X', 'Key', 'D', true, 'Yes|D|d|');
    end;

    [Test]
    procedure FindFirst_Own_Renamed_Last_Used()
    begin
        Cell('A,B,C,D', 'D', 'X', 'First', 'd', true, 'Yes|D|d|');
    end;

    [Test]
    procedure GoToRecord_Own_Deleted_Only_Used()
    begin
        Cell('A', 'A', '', 'Rec', 'A', true, 'Yes|A|a|');
    end;

    [Test]
    procedure GoToKey_Own_Deleted_Only_Used()
    begin
        Cell('A', 'A', '', 'Key', 'A', true, 'Yes|A|a|');
    end;

    [Test]
    procedure FindFirst_Own_Deleted_Only_Used()
    begin
        Cell('A', 'A', '', 'First', 'a', true, 'Yes|A|a|');
    end;
}

codeunit 78981 "NBZ Row Gone LE"
{
    // The page: a list opened to edit.
    Subtype = Test;
    TestPermissions = Disabled;

    /// Stands on row At, deletes it (NewKey empty), renames it to NewKey or leaves it (NewKey = At), makes the call, and reads the answer or the error, the row the page shows
    /// and the row triggers that ran.
    local procedure Cell(Codes: Text; At: Text; NewKey: Text; Method: Text; Target: Text; Used: Boolean; Expected: Text)
    var
        Row: Record "NBZ Row";
        Data: Codeunit "NBZ Row Gone Data";
        Log: Codeunit "NBZ Log";
        P: TestPage "NBZ List";
        Ret: Text;
        Got: Text;
    begin
        Data.Rows(Codes);
        P.OpenEdit();
        P.GoToKey(At);
        Data.Remove(Row, At, NewKey);
        Log.Reset();
        if Method = 'Rec' then
            Row."Code" := CopyStr(Target, 1, 10);
        if Used then
            case Method of
                'First':
                    Ret := Format(P.FindFirstField(P.Descr, Target));
                'Next':
                    Ret := Format(P.FindNextField(P.Descr, Target));
                'Prev':
                    Ret := Format(P.FindPreviousField(P.Descr, Target));
                'Key':
                    Ret := Format(P.GoToKey(Target));
                'Rec':
                    Ret := Format(P.GoToRecord(Row));
                'Int':
                    Ret := Format(P.GoToKey(5));
            end
        else begin
            asserterror
            begin
                case Method of
                    'First':
                        P.FindFirstField(P.Descr, Target);
                    'Next':
                        P.FindNextField(P.Descr, Target);
                    'Prev':
                        P.FindPreviousField(P.Descr, Target);
                    'Key':
                        P.GoToKey(Target);
                    'Rec':
                        P.GoToRecord(Row);
                    'Int':
                        P.GoToKey(5);
                end;
                Error('noerr');
            end;
            Ret := GetLastErrorText() + '/' + GetLastErrorCode();
        end;
        Got := StrSubstNo('%1|%2|%3|%4', Ret, P."Code".Value(), P.Descr.Value(), Log.Get());
        if Got <> Expected then
            Error('%1', Got);
    end;

    [Test]
    procedure FindFirst_Deleted_First_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'A', '', 'First', 'z', true, 'No|||');
    end;

    [Test]
    procedure FindFirst_Deleted_First_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'A', '', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|||');
    end;

    [Test]
    procedure FindFirst_Deleted_Mid_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'B', '', 'First', 'z', true, 'No|||');
    end;

    [Test]
    procedure FindFirst_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|||');
    end;

    [Test]
    procedure FindFirst_Deleted_Last_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'D', '', 'First', 'z', true, 'No|||');
    end;

    [Test]
    procedure FindFirst_Deleted_Last_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'D', '', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|||');
    end;

    [Test]
    procedure FindFirst_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'First', 'z', true, 'No|||');
    end;

    [Test]
    procedure FindFirst_Deleted_Only_NoSuchRow_Stmt()
    begin
        Cell('A', 'A', '', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|||');
    end;

    [Test]
    procedure FindFirst_Own_Deleted_Mid_Used()
    begin
        Cell('A,B,C,D', 'B', '', 'First', 'b', true, 'Yes|B|b|');
    end;

    [Test]
    procedure FindFirst_Own_Deleted_Mid_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'First', 'b', false, 'noerr/Dialog|B|b|');
    end;

    [Test]
    procedure FindFirst_Renamed_First_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'A', 'X', 'First', 'z', true, 'No|||');
    end;

    [Test]
    procedure FindFirst_Renamed_Mid_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'B', 'X', 'First', 'z', true, 'No|||');
    end;

    [Test]
    procedure FindFirst_Renamed_Last_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'D', 'X', 'First', 'z', true, 'No|||');
    end;

    [Test]
    procedure FindFirst_Renamed_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', 'X', 'First', 'z', true, 'No|||');
    end;

    [Test]
    procedure FindNext_Deleted_First_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'A', '', 'Next', 'z', true, 'No|||');
    end;

    [Test]
    procedure FindNext_Deleted_First_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'A', '', 'Next', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|||');
    end;

    [Test]
    procedure FindNext_Deleted_Mid_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'B', '', 'Next', 'z', true, 'No|||');
    end;

    [Test]
    procedure FindNext_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Next', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|||');
    end;

    [Test]
    procedure FindNext_Deleted_Last_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'D', '', 'Next', 'z', true, 'No|||');
    end;

    [Test]
    procedure FindNext_Deleted_Last_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'D', '', 'Next', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|||');
    end;

    [Test]
    procedure FindNext_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'Next', 'z', true, 'No|||');
    end;

    [Test]
    procedure FindNext_Deleted_Only_NoSuchRow_Stmt()
    begin
        Cell('A', 'A', '', 'Next', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|||');
    end;

    [Test]
    procedure FindNext_Renamed_First_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'A', 'X', 'Next', 'z', true, 'No|||');
    end;

    [Test]
    procedure FindNext_Renamed_Mid_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'B', 'X', 'Next', 'z', true, 'No|||');
    end;

    [Test]
    procedure FindNext_Renamed_Last_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'D', 'X', 'Next', 'z', true, 'No|||');
    end;

    [Test]
    procedure FindNext_Renamed_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', 'X', 'Next', 'z', true, 'No|||');
    end;

    [Test]
    procedure FindPrev_Deleted_First_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'A', '', 'Prev', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindPrev_Deleted_First_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'A', '', 'Prev', 'z', false, 'noerr/Dialog|A|a|');
    end;

    [Test]
    procedure FindPrev_Deleted_Mid_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'B', '', 'Prev', 'z', true, 'No|B|b|');
    end;

    [Test]
    procedure FindPrev_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Prev', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|B|b|');
    end;

    [Test]
    procedure FindPrev_Deleted_Last_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'D', '', 'Prev', 'z', true, 'No|D|d|');
    end;

    [Test]
    procedure FindPrev_Deleted_Last_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'D', '', 'Prev', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;

    [Test]
    procedure FindPrev_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'Prev', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindPrev_Deleted_Only_NoSuchRow_Stmt()
    begin
        Cell('A', 'A', '', 'Prev', 'z', false, 'noerr/Dialog|A|a|');
    end;

    [Test]
    procedure FindPrev_Renamed_First_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'A', 'X', 'Prev', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindPrev_Renamed_Mid_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'B', 'X', 'Prev', 'z', true, 'No|B|b|');
    end;

    [Test]
    procedure FindPrev_Renamed_Last_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'D', 'X', 'Prev', 'z', true, 'No|D|d|');
    end;

    [Test]
    procedure FindPrev_Renamed_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', 'X', 'Prev', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure GoToKey_Deleted_First_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'A', '', 'Key', 'ZZ', true, 'No|||');
    end;

    [Test]
    procedure GoToKey_Deleted_First_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'A', '', 'Key', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|||');
    end;

    [Test]
    procedure GoToKey_Deleted_Mid_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'B', '', 'Key', 'ZZ', true, 'No|||');
    end;

    [Test]
    procedure GoToKey_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Key', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|||');
    end;

    [Test]
    procedure GoToKey_Deleted_Last_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'D', '', 'Key', 'ZZ', true, 'No|||');
    end;

    [Test]
    procedure GoToKey_Deleted_Last_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'D', '', 'Key', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|||');
    end;

    [Test]
    procedure GoToKey_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'Key', 'ZZ', true, 'No|||');
    end;

    [Test]
    procedure GoToKey_Deleted_Only_NoSuchRow_Stmt()
    begin
        Cell('A', 'A', '', 'Key', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|||');
    end;

    [Test]
    procedure GoToKey_Own_Deleted_Mid_Used()
    begin
        Cell('A,B,C,D', 'B', '', 'Key', 'B', true, 'Yes|B|b|');
    end;

    [Test]
    procedure GoToKey_Own_Deleted_Mid_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Key', 'B', false, 'noerr/Dialog|B|b|');
    end;

    [Test]
    procedure GoToKey_Renamed_First_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'A', 'X', 'Key', 'ZZ', true, 'No|||');
    end;

    [Test]
    procedure GoToKey_Renamed_Mid_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'B', 'X', 'Key', 'ZZ', true, 'No|||');
    end;

    [Test]
    procedure GoToKey_Renamed_Last_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'D', 'X', 'Key', 'ZZ', true, 'No|||');
    end;

    [Test]
    procedure GoToKey_Renamed_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', 'X', 'Key', 'ZZ', true, 'No|||');
    end;

    [Test]
    procedure GoToRecord_Deleted_First_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'A', '', 'Rec', 'ZZ', true, 'No|||');
    end;

    [Test]
    procedure GoToRecord_Deleted_First_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'A', '', 'Rec', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|||');
    end;

    [Test]
    procedure GoToRecord_Deleted_Mid_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'B', '', 'Rec', 'ZZ', true, 'No|||');
    end;

    [Test]
    procedure GoToRecord_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Rec', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|||');
    end;

    [Test]
    procedure GoToRecord_Deleted_Last_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'D', '', 'Rec', 'ZZ', true, 'No|||');
    end;

    [Test]
    procedure GoToRecord_Deleted_Last_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'D', '', 'Rec', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|||');
    end;

    [Test]
    procedure GoToRecord_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'Rec', 'ZZ', true, 'No|||');
    end;

    [Test]
    procedure GoToRecord_Deleted_Only_NoSuchRow_Stmt()
    begin
        Cell('A', 'A', '', 'Rec', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|||');
    end;

    [Test]
    procedure GoToRecord_Renamed_First_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'A', 'X', 'Rec', 'ZZ', true, 'No|||');
    end;

    [Test]
    procedure GoToRecord_Renamed_Mid_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'B', 'X', 'Rec', 'ZZ', true, 'No|||');
    end;

    [Test]
    procedure GoToRecord_Renamed_Last_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'D', 'X', 'Rec', 'ZZ', true, 'No|||');
    end;

    [Test]
    procedure GoToRecord_Renamed_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', 'X', 'Rec', 'ZZ', true, 'No|||');
    end;

    [Test]
    procedure GoToKey_Lowercase_Deleted_Mid_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Key', 'zz', false, 'The row does not exist on the TestPage./TestRowNotFound|||');
    end;

    [Test]
    procedure GoToKey_Lowercase_Deleted_Only_Used()
    begin
        Cell('A', 'A', '', 'Key', 'zz', true, 'No|||');
    end;

    [Test]
    procedure GoToKey_OwnLowercase_Deleted_Mid_Used()
    begin
        Cell('A,B,C,D', 'B', '', 'Key', 'b', true, 'No|||');
    end;

    [Test]
    procedure GoToKey_OwnLowercase_Deleted_Mid_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Key', 'b', false, 'The row does not exist on the TestPage./TestRowNotFound|||');
    end;

    [Test]
    procedure GoToKey_Integer_Deleted_Mid_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Int', '', false, 'The row does not exist on the TestPage./TestRowNotFound|||');
    end;

    [Test]
    procedure GoToKey_Integer_Deleted_Only_Used()
    begin
        Cell('A', 'A', '', 'Int', '', true, 'No|||');
    end;

    [Test]
    procedure GoToRecord_Own_Deleted_First_Used()
    begin
        Cell('A,B,C,D', 'A', '', 'Rec', 'A', true, 'Yes|A|a|');
    end;

    [Test]
    procedure GoToKey_Own_Deleted_First_Used()
    begin
        Cell('A,B,C,D', 'A', '', 'Key', 'A', true, 'Yes|A|a|');
    end;

    [Test]
    procedure FindFirst_Own_Deleted_First_Used()
    begin
        Cell('A,B,C,D', 'A', '', 'First', 'a', true, 'Yes|A|a|');
    end;

    [Test]
    procedure GoToRecord_Own_Renamed_First_Used()
    begin
        Cell('A,B,C,D', 'A', 'X', 'Rec', 'A', true, 'Yes|A|a|');
    end;

    [Test]
    procedure GoToKey_Own_Renamed_First_Used()
    begin
        Cell('A,B,C,D', 'A', 'X', 'Key', 'A', true, 'Yes|A|a|');
    end;

    [Test]
    procedure FindFirst_Own_Renamed_First_Used()
    begin
        Cell('A,B,C,D', 'A', 'X', 'First', 'a', true, 'Yes|A|a|');
    end;

    [Test]
    procedure GoToRecord_Own_Deleted_Mid_Used()
    begin
        Cell('A,B,C,D', 'B', '', 'Rec', 'B', true, 'Yes|B|b|');
    end;

    [Test]
    procedure GoToRecord_Own_Deleted_Last_Used()
    begin
        Cell('A,B,C,D', 'D', '', 'Rec', 'D', true, 'Yes|D|d|');
    end;

    [Test]
    procedure GoToKey_Own_Deleted_Last_Used()
    begin
        Cell('A,B,C,D', 'D', '', 'Key', 'D', true, 'Yes|D|d|');
    end;

    [Test]
    procedure FindFirst_Own_Deleted_Last_Used()
    begin
        Cell('A,B,C,D', 'D', '', 'First', 'd', true, 'Yes|D|d|');
    end;

    [Test]
    procedure GoToRecord_Own_Renamed_Last_Used()
    begin
        Cell('A,B,C,D', 'D', 'X', 'Rec', 'D', true, 'Yes|D|d|');
    end;

    [Test]
    procedure GoToKey_Own_Renamed_Last_Used()
    begin
        Cell('A,B,C,D', 'D', 'X', 'Key', 'D', true, 'Yes|D|d|');
    end;

    [Test]
    procedure FindFirst_Own_Renamed_Last_Used()
    begin
        Cell('A,B,C,D', 'D', 'X', 'First', 'd', true, 'Yes|D|d|');
    end;

    [Test]
    procedure GoToRecord_Own_Deleted_Only_Used()
    begin
        Cell('A', 'A', '', 'Rec', 'A', true, 'Yes|A|a|');
    end;

    [Test]
    procedure GoToKey_Own_Deleted_Only_Used()
    begin
        Cell('A', 'A', '', 'Key', 'A', true, 'Yes|A|a|');
    end;

    [Test]
    procedure FindFirst_Own_Deleted_Only_Used()
    begin
        Cell('A', 'A', '', 'First', 'a', true, 'Yes|A|a|');
    end;
}

codeunit 78982 "NBZ Row Gone LR"
{
    // The page: a list with Editable = false.
    Subtype = Test;
    TestPermissions = Disabled;

    /// Stands on row At, deletes it (NewKey empty), renames it to NewKey or leaves it (NewKey = At), makes the call, and reads the answer or the error, the row the page shows
    /// and the row triggers that ran.
    local procedure Cell(Codes: Text; At: Text; NewKey: Text; Method: Text; Target: Text; Used: Boolean; Expected: Text)
    var
        Row: Record "NBZ Row";
        Data: Codeunit "NBZ Row Gone Data";
        Log: Codeunit "NBZ Log";
        P: TestPage "NBZ RList";
        Ret: Text;
        Got: Text;
    begin
        Data.Rows(Codes);
        P.OpenEdit();
        P.GoToKey(At);
        Data.Remove(Row, At, NewKey);
        Log.Reset();
        if Method = 'Rec' then
            Row."Code" := CopyStr(Target, 1, 10);
        if Used then
            case Method of
                'First':
                    Ret := Format(P.FindFirstField(P.Descr, Target));
                'Next':
                    Ret := Format(P.FindNextField(P.Descr, Target));
                'Prev':
                    Ret := Format(P.FindPreviousField(P.Descr, Target));
                'Key':
                    Ret := Format(P.GoToKey(Target));
                'Rec':
                    Ret := Format(P.GoToRecord(Row));
                'Int':
                    Ret := Format(P.GoToKey(5));
            end
        else begin
            asserterror
            begin
                case Method of
                    'First':
                        P.FindFirstField(P.Descr, Target);
                    'Next':
                        P.FindNextField(P.Descr, Target);
                    'Prev':
                        P.FindPreviousField(P.Descr, Target);
                    'Key':
                        P.GoToKey(Target);
                    'Rec':
                        P.GoToRecord(Row);
                    'Int':
                        P.GoToKey(5);
                end;
                Error('noerr');
            end;
            Ret := GetLastErrorText() + '/' + GetLastErrorCode();
        end;
        Got := StrSubstNo('%1|%2|%3|%4', Ret, P."Code".Value(), P.Descr.Value(), Log.Get());
        if Got <> Expected then
            Error('%1', Got);
    end;

    [Test]
    procedure FindFirst_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|B|b|');
    end;

    [Test]
    procedure FindFirst_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'First', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindFirst_Own_Deleted_Mid_Used()
    begin
        Cell('A,B,C,D', 'B', '', 'First', 'b', true, 'Yes|B|b|');
    end;

    [Test]
    procedure FindFirst_Renamed_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', 'X', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|B|b|');
    end;

    [Test]
    procedure FindNext_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Next', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|B|b|');
    end;

    [Test]
    procedure FindNext_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'Next', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindNext_Renamed_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', 'X', 'Next', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|B|b|');
    end;

    [Test]
    procedure FindPrev_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Prev', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|B|b|');
    end;

    [Test]
    procedure FindPrev_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'Prev', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindPrev_Renamed_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', 'X', 'Prev', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|B|b|');
    end;

    [Test]
    procedure GoToKey_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Key', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|B|b|');
    end;

    [Test]
    procedure GoToKey_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'Key', 'ZZ', true, 'No|A|a|');
    end;

    [Test]
    procedure GoToKey_Own_Deleted_Mid_Used()
    begin
        Cell('A,B,C,D', 'B', '', 'Key', 'B', true, 'Yes|B|b|');
    end;

    [Test]
    procedure GoToKey_Renamed_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', 'X', 'Key', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|B|b|');
    end;

    [Test]
    procedure GoToRecord_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Rec', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|B|b|');
    end;

    [Test]
    procedure GoToRecord_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'Rec', 'ZZ', true, 'No|A|a|');
    end;

    [Test]
    procedure GoToRecord_Renamed_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', 'X', 'Rec', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|B|b|');
    end;

    [Test]
    procedure GoToKey_Lowercase_Deleted_Mid_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Key', 'zz', false, 'The row does not exist on the TestPage./TestRowNotFound|B|b|');
    end;

    [Test]
    procedure GoToKey_OwnLowercase_Deleted_Mid_Used()
    begin
        Cell('A,B,C,D', 'B', '', 'Key', 'b', true, 'No|B|b|');
    end;

    [Test]
    procedure GoToKey_Integer_Deleted_Mid_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Int', '', false, 'The row does not exist on the TestPage./TestRowNotFound|B|b|');
    end;

    [Test]
    procedure GoToRecord_Own_Deleted_Mid_Used()
    begin
        Cell('A,B,C,D', 'B', '', 'Rec', 'B', true, 'Yes|B|b|');
    end;
}

codeunit 78983 "NBZ Row Gone LN"
{
    // The page: a list with InsertAllowed = false.
    Subtype = Test;
    TestPermissions = Disabled;

    /// Stands on row At, deletes it (NewKey empty), renames it to NewKey or leaves it (NewKey = At), makes the call, and reads the answer or the error, the row the page shows
    /// and the row triggers that ran.
    local procedure Cell(Codes: Text; At: Text; NewKey: Text; Method: Text; Target: Text; Used: Boolean; Expected: Text)
    var
        Row: Record "NBZ Row";
        Data: Codeunit "NBZ Row Gone Data";
        Log: Codeunit "NBZ Log";
        P: TestPage "NBZ NList";
        Ret: Text;
        Got: Text;
    begin
        Data.Rows(Codes);
        P.OpenEdit();
        P.GoToKey(At);
        Data.Remove(Row, At, NewKey);
        Log.Reset();
        if Method = 'Rec' then
            Row."Code" := CopyStr(Target, 1, 10);
        if Used then
            case Method of
                'First':
                    Ret := Format(P.FindFirstField(P.Descr, Target));
                'Next':
                    Ret := Format(P.FindNextField(P.Descr, Target));
                'Prev':
                    Ret := Format(P.FindPreviousField(P.Descr, Target));
                'Key':
                    Ret := Format(P.GoToKey(Target));
                'Rec':
                    Ret := Format(P.GoToRecord(Row));
                'Int':
                    Ret := Format(P.GoToKey(5));
            end
        else begin
            asserterror
            begin
                case Method of
                    'First':
                        P.FindFirstField(P.Descr, Target);
                    'Next':
                        P.FindNextField(P.Descr, Target);
                    'Prev':
                        P.FindPreviousField(P.Descr, Target);
                    'Key':
                        P.GoToKey(Target);
                    'Rec':
                        P.GoToRecord(Row);
                    'Int':
                        P.GoToKey(5);
                end;
                Error('noerr');
            end;
            Ret := GetLastErrorText() + '/' + GetLastErrorCode();
        end;
        Got := StrSubstNo('%1|%2|%3|%4', Ret, P."Code".Value(), P.Descr.Value(), Log.Get());
        if Got <> Expected then
            Error('%1', Got);
    end;

    [Test]
    procedure FindFirst_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|B|b|');
    end;

    [Test]
    procedure FindFirst_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'First', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindFirst_Own_Deleted_Mid_Used()
    begin
        Cell('A,B,C,D', 'B', '', 'First', 'b', true, 'Yes|B|b|');
    end;

    [Test]
    procedure FindFirst_Renamed_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', 'X', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|B|b|');
    end;

    [Test]
    procedure FindNext_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Next', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|B|b|');
    end;

    [Test]
    procedure FindNext_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'Next', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindNext_Renamed_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', 'X', 'Next', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|B|b|');
    end;

    [Test]
    procedure FindPrev_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Prev', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|B|b|');
    end;

    [Test]
    procedure FindPrev_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'Prev', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindPrev_Renamed_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', 'X', 'Prev', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|B|b|');
    end;

    [Test]
    procedure GoToKey_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Key', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|B|b|');
    end;

    [Test]
    procedure GoToKey_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'Key', 'ZZ', true, 'No|A|a|');
    end;

    [Test]
    procedure GoToKey_Own_Deleted_Mid_Used()
    begin
        Cell('A,B,C,D', 'B', '', 'Key', 'B', true, 'Yes|B|b|');
    end;

    [Test]
    procedure GoToKey_Renamed_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', 'X', 'Key', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|B|b|');
    end;

    [Test]
    procedure GoToRecord_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Rec', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|B|b|');
    end;

    [Test]
    procedure GoToRecord_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'Rec', 'ZZ', true, 'No|A|a|');
    end;

    [Test]
    procedure GoToRecord_Renamed_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', 'X', 'Rec', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|B|b|');
    end;

    [Test]
    procedure GoToKey_Lowercase_Deleted_Mid_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Key', 'zz', false, 'The row does not exist on the TestPage./TestRowNotFound|B|b|');
    end;

    [Test]
    procedure GoToKey_OwnLowercase_Deleted_Mid_Used()
    begin
        Cell('A,B,C,D', 'B', '', 'Key', 'b', true, 'No|B|b|');
    end;

    [Test]
    procedure GoToKey_Integer_Deleted_Mid_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Int', '', false, 'The row does not exist on the TestPage./TestRowNotFound|B|b|');
    end;

    [Test]
    procedure GoToRecord_Own_Deleted_Mid_Used()
    begin
        Cell('A,B,C,D', 'B', '', 'Rec', 'B', true, 'Yes|B|b|');
    end;
}

codeunit 78984 "NBZ Row Gone LP"
{
    // The page: a list with a part.
    Subtype = Test;
    TestPermissions = Disabled;

    /// Stands on row At, deletes it (NewKey empty), renames it to NewKey or leaves it (NewKey = At), makes the call, and reads the answer or the error, the row the page shows
    /// and the row triggers that ran.
    local procedure Cell(Codes: Text; At: Text; NewKey: Text; Method: Text; Target: Text; Used: Boolean; Expected: Text)
    var
        Row: Record "NBZ Row";
        Data: Codeunit "NBZ Row Gone Data";
        Log: Codeunit "NBZ Log";
        P: TestPage "NBZ PartList";
        Ret: Text;
        Got: Text;
    begin
        Data.Rows(Codes);
        P.OpenEdit();
        P.GoToKey(At);
        Data.Remove(Row, At, NewKey);
        Log.Reset();
        if Method = 'Rec' then
            Row."Code" := CopyStr(Target, 1, 10);
        if Used then
            case Method of
                'First':
                    Ret := Format(P.FindFirstField(P.Descr, Target));
                'Next':
                    Ret := Format(P.FindNextField(P.Descr, Target));
                'Prev':
                    Ret := Format(P.FindPreviousField(P.Descr, Target));
                'Key':
                    Ret := Format(P.GoToKey(Target));
                'Rec':
                    Ret := Format(P.GoToRecord(Row));
                'Int':
                    Ret := Format(P.GoToKey(5));
            end
        else begin
            asserterror
            begin
                case Method of
                    'First':
                        P.FindFirstField(P.Descr, Target);
                    'Next':
                        P.FindNextField(P.Descr, Target);
                    'Prev':
                        P.FindPreviousField(P.Descr, Target);
                    'Key':
                        P.GoToKey(Target);
                    'Rec':
                        P.GoToRecord(Row);
                    'Int':
                        P.GoToKey(5);
                end;
                Error('noerr');
            end;
            Ret := GetLastErrorText() + '/' + GetLastErrorCode();
        end;
        Got := StrSubstNo('%1|%2|%3|%4', Ret, P."Code".Value(), P.Descr.Value(), Log.Get());
        if Got <> Expected then
            Error('%1', Got);
    end;

    [Test]
    procedure FindFirst_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|||');
    end;

    [Test]
    procedure FindFirst_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'First', 'z', true, 'No|||');
    end;

    [Test]
    procedure FindFirst_Own_Deleted_Mid_Used()
    begin
        Cell('A,B,C,D', 'B', '', 'First', 'b', true, 'Yes|B|b|');
    end;

    [Test]
    procedure FindFirst_Renamed_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', 'X', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|||');
    end;

    [Test]
    procedure FindNext_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Next', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|||');
    end;

    [Test]
    procedure FindNext_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'Next', 'z', true, 'No|||');
    end;

    [Test]
    procedure FindNext_Renamed_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', 'X', 'Next', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|||');
    end;

    [Test]
    procedure FindPrev_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Prev', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|B|b|');
    end;

    [Test]
    procedure FindPrev_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'Prev', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindPrev_Renamed_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', 'X', 'Prev', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|B|b|');
    end;

    [Test]
    procedure GoToKey_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Key', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|||');
    end;

    [Test]
    procedure GoToKey_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'Key', 'ZZ', true, 'No|||');
    end;

    [Test]
    procedure GoToKey_Own_Deleted_Mid_Used()
    begin
        Cell('A,B,C,D', 'B', '', 'Key', 'B', true, 'Yes|B|b|');
    end;

    [Test]
    procedure GoToKey_Renamed_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', 'X', 'Key', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|||');
    end;

    [Test]
    procedure GoToRecord_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Rec', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|||');
    end;

    [Test]
    procedure GoToRecord_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'Rec', 'ZZ', true, 'No|||');
    end;

    [Test]
    procedure GoToRecord_Renamed_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', 'X', 'Rec', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|||');
    end;

    [Test]
    procedure GoToKey_Lowercase_Deleted_Mid_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Key', 'zz', false, 'The row does not exist on the TestPage./TestRowNotFound|||');
    end;

    [Test]
    procedure GoToKey_OwnLowercase_Deleted_Mid_Used()
    begin
        Cell('A,B,C,D', 'B', '', 'Key', 'b', true, 'No|||');
    end;

    [Test]
    procedure GoToKey_Integer_Deleted_Mid_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Int', '', false, 'The row does not exist on the TestPage./TestRowNotFound|||');
    end;

    [Test]
    procedure GoToRecord_Own_Deleted_Mid_Used()
    begin
        Cell('A,B,C,D', 'B', '', 'Rec', 'B', true, 'Yes|B|b|');
    end;
}

codeunit 78985 "NBZ Row Gone CV"
{
    // The page: a card opened to view.
    Subtype = Test;
    TestPermissions = Disabled;

    /// Stands on row At, deletes it (NewKey empty), renames it to NewKey or leaves it (NewKey = At), makes the call, and reads the answer or the error, the row the page shows
    /// and the row triggers that ran.
    local procedure Cell(Codes: Text; At: Text; NewKey: Text; Method: Text; Target: Text; Used: Boolean; Expected: Text)
    var
        Row: Record "NBZ Row";
        Data: Codeunit "NBZ Row Gone Data";
        Log: Codeunit "NBZ Log";
        P: TestPage "NBZ Card";
        Ret: Text;
        Got: Text;
    begin
        Data.Rows(Codes);
        P.OpenView();
        P.GoToKey(At);
        Data.Remove(Row, At, NewKey);
        Log.Reset();
        if Method = 'Rec' then
            Row."Code" := CopyStr(Target, 1, 10);
        if Used then
            case Method of
                'First':
                    Ret := Format(P.FindFirstField(P.Descr, Target));
                'Next':
                    Ret := Format(P.FindNextField(P.Descr, Target));
                'Prev':
                    Ret := Format(P.FindPreviousField(P.Descr, Target));
                'Key':
                    Ret := Format(P.GoToKey(Target));
                'Rec':
                    Ret := Format(P.GoToRecord(Row));
                'Int':
                    Ret := Format(P.GoToKey(5));
            end
        else begin
            asserterror
            begin
                case Method of
                    'First':
                        P.FindFirstField(P.Descr, Target);
                    'Next':
                        P.FindNextField(P.Descr, Target);
                    'Prev':
                        P.FindPreviousField(P.Descr, Target);
                    'Key':
                        P.GoToKey(Target);
                    'Rec':
                        P.GoToRecord(Row);
                    'Int':
                        P.GoToKey(5);
                end;
                Error('noerr');
            end;
            Ret := GetLastErrorText() + '/' + GetLastErrorCode();
        end;
        Got := StrSubstNo('%1|%2|%3|%4', Ret, P."Code".Value(), P.Descr.Value(), Log.Get());
        if Got <> Expected then
            Error('%1', Got);
    end;

    [Test]
    procedure FindFirst_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;

    [Test]
    procedure FindFirst_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'First', 'z', true, 'No|||');
    end;

    [Test]
    procedure FindFirst_Renamed_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', 'X', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|X|b|');
    end;

    [Test]
    procedure FindNext_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Next', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;

    [Test]
    procedure FindNext_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'Next', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindNext_Renamed_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', 'X', 'Next', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|X|b|');
    end;

    [Test]
    procedure FindPrev_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Prev', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;

    [Test]
    procedure FindPrev_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'Prev', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindPrev_Renamed_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', 'X', 'Prev', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|X|b|');
    end;

    [Test]
    procedure GoToKey_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Key', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;

    [Test]
    procedure GoToKey_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'Key', 'ZZ', true, 'No|||');
    end;

    [Test]
    procedure GoToKey_Renamed_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', 'X', 'Key', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|X|b|');
    end;

    [Test]
    procedure GoToRecord_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Rec', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;

    [Test]
    procedure GoToRecord_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'Rec', 'ZZ', true, 'No|||');
    end;

    [Test]
    procedure GoToRecord_Renamed_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', 'X', 'Rec', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|X|b|');
    end;

    [Test]
    procedure GoToKey_Lowercase_Deleted_Mid_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Key', 'zz', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;

    [Test]
    procedure GoToKey_OwnLowercase_Deleted_Mid_Used()
    begin
        Cell('A,B,C,D', 'B', '', 'Key', 'b', true, 'No|D|d|');
    end;

    [Test]
    procedure GoToKey_Integer_Deleted_Mid_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Int', '', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;
}

codeunit 78986 "NBZ Row Gone CE"
{
    // The page: a card opened to edit.
    Subtype = Test;
    TestPermissions = Disabled;

    /// Stands on row At, deletes it (NewKey empty), renames it to NewKey or leaves it (NewKey = At), makes the call, and reads the answer or the error, the row the page shows
    /// and the row triggers that ran.
    local procedure Cell(Codes: Text; At: Text; NewKey: Text; Method: Text; Target: Text; Used: Boolean; Expected: Text)
    var
        Row: Record "NBZ Row";
        Data: Codeunit "NBZ Row Gone Data";
        Log: Codeunit "NBZ Log";
        P: TestPage "NBZ Card";
        Ret: Text;
        Got: Text;
    begin
        Data.Rows(Codes);
        P.OpenEdit();
        P.GoToKey(At);
        Data.Remove(Row, At, NewKey);
        Log.Reset();
        if Method = 'Rec' then
            Row."Code" := CopyStr(Target, 1, 10);
        if Used then
            case Method of
                'First':
                    Ret := Format(P.FindFirstField(P.Descr, Target));
                'Next':
                    Ret := Format(P.FindNextField(P.Descr, Target));
                'Prev':
                    Ret := Format(P.FindPreviousField(P.Descr, Target));
                'Key':
                    Ret := Format(P.GoToKey(Target));
                'Rec':
                    Ret := Format(P.GoToRecord(Row));
                'Int':
                    Ret := Format(P.GoToKey(5));
            end
        else begin
            asserterror
            begin
                case Method of
                    'First':
                        P.FindFirstField(P.Descr, Target);
                    'Next':
                        P.FindNextField(P.Descr, Target);
                    'Prev':
                        P.FindPreviousField(P.Descr, Target);
                    'Key':
                        P.GoToKey(Target);
                    'Rec':
                        P.GoToRecord(Row);
                    'Int':
                        P.GoToKey(5);
                end;
                Error('noerr');
            end;
            Ret := GetLastErrorText() + '/' + GetLastErrorCode();
        end;
        Got := StrSubstNo('%1|%2|%3|%4', Ret, P."Code".Value(), P.Descr.Value(), Log.Get());
        if Got <> Expected then
            Error('%1', Got);
    end;

    [Test]
    procedure FindFirst_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;

    [Test]
    procedure FindFirst_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'First', 'z', true, 'No|||');
    end;

    [Test]
    procedure FindFirst_Renamed_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', 'X', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|X|b|');
    end;

    [Test]
    procedure FindNext_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Next', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;

    [Test]
    procedure FindNext_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'Next', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindNext_Renamed_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', 'X', 'Next', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|X|b|');
    end;

    [Test]
    procedure FindPrev_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Prev', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;

    [Test]
    procedure FindPrev_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'Prev', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindPrev_Renamed_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', 'X', 'Prev', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|X|b|');
    end;

    [Test]
    procedure GoToKey_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Key', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;

    [Test]
    procedure GoToKey_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'Key', 'ZZ', true, 'No|||');
    end;

    [Test]
    procedure GoToKey_Renamed_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', 'X', 'Key', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|X|b|');
    end;

    [Test]
    procedure GoToRecord_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Rec', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;

    [Test]
    procedure GoToRecord_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'Rec', 'ZZ', true, 'No|||');
    end;

    [Test]
    procedure GoToRecord_Renamed_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', 'X', 'Rec', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|X|b|');
    end;

    [Test]
    procedure GoToKey_Lowercase_Deleted_Mid_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Key', 'zz', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;

    [Test]
    procedure GoToKey_OwnLowercase_Deleted_Mid_Used()
    begin
        Cell('A,B,C,D', 'B', '', 'Key', 'b', true, 'No|D|d|');
    end;

    [Test]
    procedure GoToKey_Integer_Deleted_Mid_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Int', '', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;
}

codeunit 78987 "NBZ Row Gone CR"
{
    // The page: a card with Editable = false.
    Subtype = Test;
    TestPermissions = Disabled;

    /// Stands on row At, deletes it (NewKey empty), renames it to NewKey or leaves it (NewKey = At), makes the call, and reads the answer or the error, the row the page shows
    /// and the row triggers that ran.
    local procedure Cell(Codes: Text; At: Text; NewKey: Text; Method: Text; Target: Text; Used: Boolean; Expected: Text)
    var
        Row: Record "NBZ Row";
        Data: Codeunit "NBZ Row Gone Data";
        Log: Codeunit "NBZ Log";
        P: TestPage "NBZ RCard";
        Ret: Text;
        Got: Text;
    begin
        Data.Rows(Codes);
        P.OpenEdit();
        P.GoToKey(At);
        Data.Remove(Row, At, NewKey);
        Log.Reset();
        if Method = 'Rec' then
            Row."Code" := CopyStr(Target, 1, 10);
        if Used then
            case Method of
                'First':
                    Ret := Format(P.FindFirstField(P.Descr, Target));
                'Next':
                    Ret := Format(P.FindNextField(P.Descr, Target));
                'Prev':
                    Ret := Format(P.FindPreviousField(P.Descr, Target));
                'Key':
                    Ret := Format(P.GoToKey(Target));
                'Rec':
                    Ret := Format(P.GoToRecord(Row));
                'Int':
                    Ret := Format(P.GoToKey(5));
            end
        else begin
            asserterror
            begin
                case Method of
                    'First':
                        P.FindFirstField(P.Descr, Target);
                    'Next':
                        P.FindNextField(P.Descr, Target);
                    'Prev':
                        P.FindPreviousField(P.Descr, Target);
                    'Key':
                        P.GoToKey(Target);
                    'Rec':
                        P.GoToRecord(Row);
                    'Int':
                        P.GoToKey(5);
                end;
                Error('noerr');
            end;
            Ret := GetLastErrorText() + '/' + GetLastErrorCode();
        end;
        Got := StrSubstNo('%1|%2|%3|%4', Ret, P."Code".Value(), P.Descr.Value(), Log.Get());
        if Got <> Expected then
            Error('%1', Got);
    end;

    [Test]
    procedure FindFirst_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;

    [Test]
    procedure FindFirst_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'First', 'z', true, 'No|||');
    end;

    [Test]
    procedure FindFirst_Renamed_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', 'X', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|X|b|');
    end;

    [Test]
    procedure FindNext_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Next', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;

    [Test]
    procedure FindNext_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'Next', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindNext_Renamed_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', 'X', 'Next', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|X|b|');
    end;

    [Test]
    procedure FindPrev_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Prev', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;

    [Test]
    procedure FindPrev_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'Prev', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindPrev_Renamed_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', 'X', 'Prev', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|X|b|');
    end;

    [Test]
    procedure GoToKey_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Key', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;

    [Test]
    procedure GoToKey_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'Key', 'ZZ', true, 'No|||');
    end;

    [Test]
    procedure GoToKey_Renamed_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', 'X', 'Key', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|X|b|');
    end;

    [Test]
    procedure GoToRecord_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Rec', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;

    [Test]
    procedure GoToRecord_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'Rec', 'ZZ', true, 'No|||');
    end;

    [Test]
    procedure GoToRecord_Renamed_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', 'X', 'Rec', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|X|b|');
    end;

    [Test]
    procedure GoToKey_Lowercase_Deleted_Mid_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Key', 'zz', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;

    [Test]
    procedure GoToKey_OwnLowercase_Deleted_Mid_Used()
    begin
        Cell('A,B,C,D', 'B', '', 'Key', 'b', true, 'No|D|d|');
    end;

    [Test]
    procedure GoToKey_Integer_Deleted_Mid_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Int', '', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;
}

codeunit 78988 "NBZ Row Gone CN"
{
    // The page: a card with InsertAllowed = false.
    Subtype = Test;
    TestPermissions = Disabled;

    /// Stands on row At, deletes it (NewKey empty), renames it to NewKey or leaves it (NewKey = At), makes the call, and reads the answer or the error, the row the page shows
    /// and the row triggers that ran.
    local procedure Cell(Codes: Text; At: Text; NewKey: Text; Method: Text; Target: Text; Used: Boolean; Expected: Text)
    var
        Row: Record "NBZ Row";
        Data: Codeunit "NBZ Row Gone Data";
        Log: Codeunit "NBZ Log";
        P: TestPage "NBZ NCard";
        Ret: Text;
        Got: Text;
    begin
        Data.Rows(Codes);
        P.OpenEdit();
        P.GoToKey(At);
        Data.Remove(Row, At, NewKey);
        Log.Reset();
        if Method = 'Rec' then
            Row."Code" := CopyStr(Target, 1, 10);
        if Used then
            case Method of
                'First':
                    Ret := Format(P.FindFirstField(P.Descr, Target));
                'Next':
                    Ret := Format(P.FindNextField(P.Descr, Target));
                'Prev':
                    Ret := Format(P.FindPreviousField(P.Descr, Target));
                'Key':
                    Ret := Format(P.GoToKey(Target));
                'Rec':
                    Ret := Format(P.GoToRecord(Row));
                'Int':
                    Ret := Format(P.GoToKey(5));
            end
        else begin
            asserterror
            begin
                case Method of
                    'First':
                        P.FindFirstField(P.Descr, Target);
                    'Next':
                        P.FindNextField(P.Descr, Target);
                    'Prev':
                        P.FindPreviousField(P.Descr, Target);
                    'Key':
                        P.GoToKey(Target);
                    'Rec':
                        P.GoToRecord(Row);
                    'Int':
                        P.GoToKey(5);
                end;
                Error('noerr');
            end;
            Ret := GetLastErrorText() + '/' + GetLastErrorCode();
        end;
        Got := StrSubstNo('%1|%2|%3|%4', Ret, P."Code".Value(), P.Descr.Value(), Log.Get());
        if Got <> Expected then
            Error('%1', Got);
    end;

    [Test]
    procedure FindFirst_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;

    [Test]
    procedure FindFirst_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'First', 'z', true, 'No|||');
    end;

    [Test]
    procedure FindFirst_Renamed_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', 'X', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|X|b|');
    end;

    [Test]
    procedure FindNext_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Next', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;

    [Test]
    procedure FindNext_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'Next', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindNext_Renamed_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', 'X', 'Next', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|X|b|');
    end;

    [Test]
    procedure FindPrev_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Prev', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;

    [Test]
    procedure FindPrev_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'Prev', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindPrev_Renamed_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', 'X', 'Prev', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|X|b|');
    end;

    [Test]
    procedure GoToKey_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Key', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;

    [Test]
    procedure GoToKey_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'Key', 'ZZ', true, 'No|||');
    end;

    [Test]
    procedure GoToKey_Renamed_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', 'X', 'Key', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|X|b|');
    end;

    [Test]
    procedure GoToRecord_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Rec', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;

    [Test]
    procedure GoToRecord_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'Rec', 'ZZ', true, 'No|||');
    end;

    [Test]
    procedure GoToRecord_Renamed_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', 'X', 'Rec', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|X|b|');
    end;

    [Test]
    procedure GoToKey_Lowercase_Deleted_Mid_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Key', 'zz', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;

    [Test]
    procedure GoToKey_OwnLowercase_Deleted_Mid_Used()
    begin
        Cell('A,B,C,D', 'B', '', 'Key', 'b', true, 'No|D|d|');
    end;

    [Test]
    procedure GoToKey_Integer_Deleted_Mid_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Int', '', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;
}

codeunit 78989 "NBZ Row Gone CG"
{
    // The page: a card with its own OnAfterGetRecord and OnAfterGetCurrRecord.
    Subtype = Test;
    TestPermissions = Disabled;

    /// Stands on row At, deletes it (NewKey empty), renames it to NewKey or leaves it (NewKey = At), makes the call, and reads the answer or the error, the row the page shows
    /// and the row triggers that ran.
    local procedure Cell(Codes: Text; At: Text; NewKey: Text; Method: Text; Target: Text; Used: Boolean; Expected: Text)
    var
        Row: Record "NBZ Row";
        Data: Codeunit "NBZ Row Gone Data";
        Log: Codeunit "NBZ Log";
        P: TestPage "NBZ GCard";
        Ret: Text;
        Got: Text;
    begin
        Data.Rows(Codes);
        P.OpenEdit();
        P.GoToKey(At);
        Data.Remove(Row, At, NewKey);
        Log.Reset();
        if Method = 'Rec' then
            Row."Code" := CopyStr(Target, 1, 10);
        if Used then
            case Method of
                'First':
                    Ret := Format(P.FindFirstField(P.Descr, Target));
                'Next':
                    Ret := Format(P.FindNextField(P.Descr, Target));
                'Prev':
                    Ret := Format(P.FindPreviousField(P.Descr, Target));
                'Key':
                    Ret := Format(P.GoToKey(Target));
                'Rec':
                    Ret := Format(P.GoToRecord(Row));
                'Int':
                    Ret := Format(P.GoToKey(5));
            end
        else begin
            asserterror
            begin
                case Method of
                    'First':
                        P.FindFirstField(P.Descr, Target);
                    'Next':
                        P.FindNextField(P.Descr, Target);
                    'Prev':
                        P.FindPreviousField(P.Descr, Target);
                    'Key':
                        P.GoToKey(Target);
                    'Rec':
                        P.GoToRecord(Row);
                    'Int':
                        P.GoToKey(5);
                end;
                Error('noerr');
            end;
            Ret := GetLastErrorText() + '/' + GetLastErrorCode();
        end;
        Got := StrSubstNo('%1|%2|%3|%4', Ret, P."Code".Value(), P.Descr.Value(), Log.Get());
        if Got <> Expected then
            Error('%1', Got);
    end;

    [Test]
    procedure FindFirst_Deleted_First_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'A', '', 'First', 'z', true, 'No|D|d|G:B;C:B;G:C;C:C;G:D;C:D;G:B;C:B;G:C;C:C;G:D;C:D;');
    end;

    [Test]
    procedure FindFirst_Deleted_First_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'A', '', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|G:B;C:B;G:C;C:C;G:D;C:D;G:B;C:B;G:C;C:C;G:D;C:D;');
    end;

    [Test]
    procedure FindFirst_Deleted_Mid_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'B', '', 'First', 'z', true, 'No|D|d|G:A;C:A;G:C;C:C;G:D;C:D;G:A;C:A;G:C;C:C;G:D;C:D;');
    end;

    [Test]
    procedure FindFirst_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|G:A;C:A;G:C;C:C;G:D;C:D;G:A;C:A;G:C;C:C;G:D;C:D;');
    end;

    [Test]
    procedure FindFirst_Deleted_Last_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'D', '', 'First', 'z', true, 'No|C|c|G:A;C:A;G:B;C:B;G:C;C:C;G:A;C:A;G:B;C:B;G:C;C:C;');
    end;

    [Test]
    procedure FindFirst_Deleted_Last_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'D', '', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|C|c|G:A;C:A;G:B;C:B;G:C;C:C;G:A;C:A;G:B;C:B;G:C;C:C;');
    end;

    [Test]
    procedure FindFirst_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'First', 'z', true, 'No|||C:;C:;');
    end;

    [Test]
    procedure FindFirst_Deleted_Only_NoSuchRow_Stmt()
    begin
        Cell('A', 'A', '', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|||C:;C:;');
    end;

    [Test]
    procedure FindFirst_Renamed_First_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'A', 'X', 'First', 'z', true, 'No|X|a|G:B;C:B;G:C;C:C;G:D;C:D;G:X;C:X;G:B;C:B;G:C;C:C;G:D;C:D;G:X;C:X;');
    end;

    [Test]
    procedure FindFirst_Renamed_Mid_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'B', 'X', 'First', 'z', true, 'No|X|b|G:A;C:A;G:C;C:C;G:D;C:D;G:X;C:X;G:A;C:A;G:C;C:C;G:D;C:D;G:X;C:X;');
    end;

    [Test]
    procedure FindFirst_Renamed_Last_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'D', 'X', 'First', 'z', true, 'No|X|d|G:A;C:A;G:B;C:B;G:C;C:C;G:X;C:X;G:A;C:A;G:B;C:B;G:C;C:C;G:X;C:X;');
    end;

    [Test]
    procedure FindFirst_Renamed_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', 'X', 'First', 'z', true, 'No|X|a|G:X;C:X;G:X;C:X;');
    end;

    [Test]
    procedure FindNext_Deleted_First_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'A', '', 'Next', 'z', true, 'No|D|d|G:B;C:B;G:C;C:C;G:D;C:D;G:B;C:B;G:C;C:C;G:D;C:D;');
    end;

    [Test]
    procedure FindNext_Deleted_First_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'A', '', 'Next', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|G:B;C:B;G:C;C:C;G:D;C:D;G:B;C:B;G:C;C:C;G:D;C:D;');
    end;

    [Test]
    procedure FindNext_Deleted_Mid_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'B', '', 'Next', 'z', true, 'No|D|d|G:C;C:C;G:D;C:D;G:A;C:A;G:C;C:C;G:D;C:D;');
    end;

    [Test]
    procedure FindNext_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Next', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|G:C;C:C;G:D;C:D;G:A;C:A;G:C;C:C;G:D;C:D;');
    end;

    [Test]
    procedure FindNext_Deleted_Last_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'D', '', 'Next', 'z', true, 'No|D|d|');
    end;

    [Test]
    procedure FindNext_Deleted_Last_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'D', '', 'Next', 'z', false, 'noerr/Dialog|D|d|');
    end;

    [Test]
    procedure FindNext_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'Next', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindNext_Deleted_Only_NoSuchRow_Stmt()
    begin
        Cell('A', 'A', '', 'Next', 'z', false, 'noerr/Dialog|A|a|');
    end;

    [Test]
    procedure FindNext_Renamed_First_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'A', 'X', 'Next', 'z', true, 'No|X|a|G:B;C:B;G:C;C:C;G:D;C:D;G:X;C:X;G:B;C:B;G:C;C:C;G:D;C:D;G:X;C:X;');
    end;

    [Test]
    procedure FindNext_Renamed_Mid_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'B', 'X', 'Next', 'z', true, 'No|X|b|G:C;C:C;G:D;C:D;G:X;C:X;G:A;C:A;G:C;C:C;G:D;C:D;G:X;C:X;');
    end;

    [Test]
    procedure FindNext_Renamed_Last_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'D', 'X', 'Next', 'z', true, 'No|X|d|G:X;C:X;G:A;C:A;G:B;C:B;G:C;C:C;G:X;C:X;');
    end;

    [Test]
    procedure FindNext_Renamed_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', 'X', 'Next', 'z', true, 'No|X|a|G:X;C:X;G:X;C:X;');
    end;

    [Test]
    procedure FindPrev_Deleted_First_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'A', '', 'Prev', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindPrev_Deleted_First_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'A', '', 'Prev', 'z', false, 'noerr/Dialog|A|a|');
    end;

    [Test]
    procedure FindPrev_Deleted_Mid_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'B', '', 'Prev', 'z', true, 'No|D|d|G:A;C:A;G:A;C:A;G:C;C:C;G:D;C:D;');
    end;

    [Test]
    procedure FindPrev_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Prev', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|G:A;C:A;G:A;C:A;G:C;C:C;G:D;C:D;');
    end;

    [Test]
    procedure FindPrev_Deleted_Last_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'D', '', 'Prev', 'z', true, 'No|C|c|G:C;C:C;G:B;C:B;G:A;C:A;G:A;C:A;G:B;C:B;G:C;C:C;');
    end;

    [Test]
    procedure FindPrev_Deleted_Last_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'D', '', 'Prev', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|C|c|G:C;C:C;G:B;C:B;G:A;C:A;G:A;C:A;G:B;C:B;G:C;C:C;');
    end;

    [Test]
    procedure FindPrev_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'Prev', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindPrev_Deleted_Only_NoSuchRow_Stmt()
    begin
        Cell('A', 'A', '', 'Prev', 'z', false, 'noerr/Dialog|A|a|');
    end;

    [Test]
    procedure FindPrev_Renamed_First_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'A', 'X', 'Prev', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindPrev_Renamed_Mid_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'B', 'X', 'Prev', 'z', true, 'No|X|b|G:A;C:A;G:A;C:A;G:C;C:C;G:D;C:D;G:X;C:X;');
    end;

    [Test]
    procedure FindPrev_Renamed_Last_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'D', 'X', 'Prev', 'z', true, 'No|X|d|G:C;C:C;G:B;C:B;G:A;C:A;G:A;C:A;G:B;C:B;G:C;C:C;G:X;C:X;');
    end;

    [Test]
    procedure FindPrev_Renamed_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', 'X', 'Prev', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure GoToKey_Deleted_First_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'A', '', 'Key', 'ZZ', true, 'No|D|d|G:B;C:B;G:C;C:C;G:D;C:D;G:B;C:B;G:C;C:C;G:D;C:D;');
    end;

    [Test]
    procedure GoToKey_Deleted_First_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'A', '', 'Key', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|G:B;C:B;G:C;C:C;G:D;C:D;G:B;C:B;G:C;C:C;G:D;C:D;');
    end;

    [Test]
    procedure GoToKey_Deleted_Mid_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'B', '', 'Key', 'ZZ', true, 'No|D|d|G:A;C:A;G:C;C:C;G:D;C:D;G:A;C:A;G:C;C:C;G:D;C:D;');
    end;

    [Test]
    procedure GoToKey_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Key', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|G:A;C:A;G:C;C:C;G:D;C:D;G:A;C:A;G:C;C:C;G:D;C:D;');
    end;

    [Test]
    procedure GoToKey_Deleted_Last_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'D', '', 'Key', 'ZZ', true, 'No|C|c|G:A;C:A;G:B;C:B;G:C;C:C;G:A;C:A;G:B;C:B;G:C;C:C;');
    end;

    [Test]
    procedure GoToKey_Deleted_Last_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'D', '', 'Key', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|C|c|G:A;C:A;G:B;C:B;G:C;C:C;G:A;C:A;G:B;C:B;G:C;C:C;');
    end;

    [Test]
    procedure GoToKey_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'Key', 'ZZ', true, 'No|||C:;C:;');
    end;

    [Test]
    procedure GoToKey_Deleted_Only_NoSuchRow_Stmt()
    begin
        Cell('A', 'A', '', 'Key', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|||C:;C:;');
    end;

    [Test]
    procedure GoToKey_Renamed_First_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'A', 'X', 'Key', 'ZZ', true, 'No|X|a|G:B;C:B;G:C;C:C;G:D;C:D;G:X;C:X;G:B;C:B;G:C;C:C;G:D;C:D;G:X;C:X;');
    end;

    [Test]
    procedure GoToKey_Renamed_Mid_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'B', 'X', 'Key', 'ZZ', true, 'No|X|b|G:A;C:A;G:C;C:C;G:D;C:D;G:X;C:X;G:A;C:A;G:C;C:C;G:D;C:D;G:X;C:X;');
    end;

    [Test]
    procedure GoToKey_Renamed_Last_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'D', 'X', 'Key', 'ZZ', true, 'No|X|d|G:A;C:A;G:B;C:B;G:C;C:C;G:X;C:X;G:A;C:A;G:B;C:B;G:C;C:C;G:X;C:X;');
    end;

    [Test]
    procedure GoToKey_Renamed_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', 'X', 'Key', 'ZZ', true, 'No|X|a|G:X;C:X;G:X;C:X;');
    end;

    [Test]
    procedure GoToRecord_Deleted_First_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'A', '', 'Rec', 'ZZ', true, 'No|D|d|G:B;C:B;G:C;C:C;G:D;C:D;G:B;C:B;G:C;C:C;G:D;C:D;');
    end;

    [Test]
    procedure GoToRecord_Deleted_First_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'A', '', 'Rec', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|G:B;C:B;G:C;C:C;G:D;C:D;G:B;C:B;G:C;C:C;G:D;C:D;');
    end;

    [Test]
    procedure GoToRecord_Deleted_Mid_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'B', '', 'Rec', 'ZZ', true, 'No|D|d|G:A;C:A;G:C;C:C;G:D;C:D;G:A;C:A;G:C;C:C;G:D;C:D;');
    end;

    [Test]
    procedure GoToRecord_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Rec', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|G:A;C:A;G:C;C:C;G:D;C:D;G:A;C:A;G:C;C:C;G:D;C:D;');
    end;

    [Test]
    procedure GoToRecord_Deleted_Last_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'D', '', 'Rec', 'ZZ', true, 'No|C|c|G:A;C:A;G:B;C:B;G:C;C:C;G:A;C:A;G:B;C:B;G:C;C:C;');
    end;

    [Test]
    procedure GoToRecord_Deleted_Last_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'D', '', 'Rec', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|C|c|G:A;C:A;G:B;C:B;G:C;C:C;G:A;C:A;G:B;C:B;G:C;C:C;');
    end;

    [Test]
    procedure GoToRecord_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'Rec', 'ZZ', true, 'No|||C:;C:;');
    end;

    [Test]
    procedure GoToRecord_Deleted_Only_NoSuchRow_Stmt()
    begin
        Cell('A', 'A', '', 'Rec', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|||C:;C:;');
    end;

    [Test]
    procedure GoToRecord_Renamed_First_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'A', 'X', 'Rec', 'ZZ', true, 'No|X|a|G:B;C:B;G:C;C:C;G:D;C:D;G:X;C:X;G:B;C:B;G:C;C:C;G:D;C:D;G:X;C:X;');
    end;

    [Test]
    procedure GoToRecord_Renamed_Mid_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'B', 'X', 'Rec', 'ZZ', true, 'No|X|b|G:A;C:A;G:C;C:C;G:D;C:D;G:X;C:X;G:A;C:A;G:C;C:C;G:D;C:D;G:X;C:X;');
    end;

    [Test]
    procedure GoToRecord_Renamed_Last_NoSuchRow_Used()
    begin
        Cell('A,B,C,D', 'D', 'X', 'Rec', 'ZZ', true, 'No|X|d|G:A;C:A;G:B;C:B;G:C;C:C;G:X;C:X;G:A;C:A;G:B;C:B;G:C;C:C;G:X;C:X;');
    end;

    [Test]
    procedure GoToRecord_Renamed_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', 'X', 'Rec', 'ZZ', true, 'No|X|a|G:X;C:X;G:X;C:X;');
    end;

    [Test]
    procedure GoToKey_Lowercase_Deleted_Mid_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Key', 'zz', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|G:A;C:A;G:C;C:C;G:D;C:D;G:A;C:A;G:C;C:C;G:D;C:D;');
    end;

    [Test]
    procedure GoToKey_Lowercase_Deleted_Only_Used()
    begin
        Cell('A', 'A', '', 'Key', 'zz', true, 'No|||C:;C:;');
    end;

    [Test]
    procedure GoToKey_OwnLowercase_Deleted_Mid_Used()
    begin
        Cell('A,B,C,D', 'B', '', 'Key', 'b', true, 'No|D|d|G:A;C:A;G:C;C:C;G:D;C:D;G:A;C:A;G:C;C:C;G:D;C:D;');
    end;

    [Test]
    procedure GoToKey_OwnLowercase_Deleted_Mid_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Key', 'b', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|G:A;C:A;G:C;C:C;G:D;C:D;G:A;C:A;G:C;C:C;G:D;C:D;');
    end;

    [Test]
    procedure GoToKey_Integer_Deleted_Mid_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Int', '', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|G:A;C:A;G:C;C:C;G:D;C:D;G:A;C:A;G:C;C:C;G:D;C:D;');
    end;

    [Test]
    procedure GoToKey_Integer_Deleted_Only_Used()
    begin
        Cell('A', 'A', '', 'Int', '', true, 'No|||C:;C:;');
    end;

    [Test]
    procedure GoToKey_Lowercase_Kept_Mid_Used()
    begin
        Cell('A,B,C,D', 'B', 'B', 'Key', 'zz', true, 'No|B|b|G:A;C:A;G:B;C:B;G:C;C:C;G:D;C:D;G:A;C:A;G:B;C:B;');
    end;

    [Test]
    procedure GoToKey_Lowercase_Kept_Mid_Stmt()
    begin
        Cell('A,B,C,D', 'B', 'B', 'Key', 'zz', false, 'The row does not exist on the TestPage./TestRowNotFound|B|b|G:A;C:A;G:B;C:B;G:C;C:C;G:D;C:D;G:A;C:A;G:B;C:B;');
    end;

    [Test]
    procedure GoToKey_Integer_Kept_Mid_Used()
    begin
        Cell('A,B,C,D', 'B', 'B', 'Int', '', true, 'No|B|b|G:A;C:A;G:B;C:B;G:C;C:C;G:D;C:D;G:A;C:A;G:B;C:B;');
    end;

    [Test]
    procedure GoToKey_Integer_Kept_Mid_Stmt()
    begin
        Cell('A,B,C,D', 'B', 'B', 'Int', '', false, 'The row does not exist on the TestPage./TestRowNotFound|B|b|G:A;C:A;G:B;C:B;G:C;C:C;G:D;C:D;G:A;C:A;G:B;C:B;');
    end;
}

codeunit 78990 "NBZ Row Gone CP"
{
    // The page: a card with a part.
    Subtype = Test;
    TestPermissions = Disabled;

    /// Stands on row At, deletes it (NewKey empty), renames it to NewKey or leaves it (NewKey = At), makes the call, and reads the answer or the error, the row the page shows
    /// and the row triggers that ran.
    local procedure Cell(Codes: Text; At: Text; NewKey: Text; Method: Text; Target: Text; Used: Boolean; Expected: Text)
    var
        Row: Record "NBZ Row";
        Data: Codeunit "NBZ Row Gone Data";
        Log: Codeunit "NBZ Log";
        P: TestPage "NBZ PartCard";
        Ret: Text;
        Got: Text;
    begin
        Data.Rows(Codes);
        P.OpenEdit();
        P.GoToKey(At);
        Data.Remove(Row, At, NewKey);
        Log.Reset();
        if Method = 'Rec' then
            Row."Code" := CopyStr(Target, 1, 10);
        if Used then
            case Method of
                'First':
                    Ret := Format(P.FindFirstField(P.Descr, Target));
                'Next':
                    Ret := Format(P.FindNextField(P.Descr, Target));
                'Prev':
                    Ret := Format(P.FindPreviousField(P.Descr, Target));
                'Key':
                    Ret := Format(P.GoToKey(Target));
                'Rec':
                    Ret := Format(P.GoToRecord(Row));
                'Int':
                    Ret := Format(P.GoToKey(5));
            end
        else begin
            asserterror
            begin
                case Method of
                    'First':
                        P.FindFirstField(P.Descr, Target);
                    'Next':
                        P.FindNextField(P.Descr, Target);
                    'Prev':
                        P.FindPreviousField(P.Descr, Target);
                    'Key':
                        P.GoToKey(Target);
                    'Rec':
                        P.GoToRecord(Row);
                    'Int':
                        P.GoToKey(5);
                end;
                Error('noerr');
            end;
            Ret := GetLastErrorText() + '/' + GetLastErrorCode();
        end;
        Got := StrSubstNo('%1|%2|%3|%4', Ret, P."Code".Value(), P.Descr.Value(), Log.Get());
        if Got <> Expected then
            Error('%1', Got);
    end;

    [Test]
    procedure FindFirst_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;

    [Test]
    procedure FindFirst_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'First', 'z', true, 'No|||');
    end;

    [Test]
    procedure FindFirst_Renamed_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', 'X', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|X|b|');
    end;

    [Test]
    procedure FindNext_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Next', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;

    [Test]
    procedure FindNext_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'Next', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindNext_Renamed_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', 'X', 'Next', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|X|b|');
    end;

    [Test]
    procedure FindPrev_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Prev', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;

    [Test]
    procedure FindPrev_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'Prev', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindPrev_Renamed_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', 'X', 'Prev', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|X|b|');
    end;

    [Test]
    procedure GoToKey_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Key', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;

    [Test]
    procedure GoToKey_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'Key', 'ZZ', true, 'No|||');
    end;

    [Test]
    procedure GoToKey_Renamed_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', 'X', 'Key', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|X|b|');
    end;

    [Test]
    procedure GoToRecord_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Rec', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;

    [Test]
    procedure GoToRecord_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'Rec', 'ZZ', true, 'No|||');
    end;

    [Test]
    procedure GoToRecord_Renamed_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', 'X', 'Rec', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|X|b|');
    end;

    [Test]
    procedure GoToKey_Lowercase_Deleted_Mid_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Key', 'zz', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;

    [Test]
    procedure GoToKey_OwnLowercase_Deleted_Mid_Used()
    begin
        Cell('A,B,C,D', 'B', '', 'Key', 'b', true, 'No|D|d|');
    end;

    [Test]
    procedure GoToKey_Integer_Deleted_Mid_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Int', '', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;
}

codeunit 78991 "NBZ Row Gone CX"
{
    // The page: a card whose page extension has OnAfterGetRecord and OnAfterGetCurrRecord.
    Subtype = Test;
    TestPermissions = Disabled;

    /// Stands on row At, deletes it (NewKey empty), renames it to NewKey or leaves it (NewKey = At), makes the call, and reads the answer or the error, the row the page shows
    /// and the row triggers that ran.
    local procedure Cell(Codes: Text; At: Text; NewKey: Text; Method: Text; Target: Text; Used: Boolean; Expected: Text)
    var
        Row: Record "NBZ Row";
        Data: Codeunit "NBZ Row Gone Data";
        Log: Codeunit "NBZ Log";
        P: TestPage "NBZ XCard";
        Ret: Text;
        Got: Text;
    begin
        Data.Rows(Codes);
        P.OpenEdit();
        P.GoToKey(At);
        Data.Remove(Row, At, NewKey);
        Log.Reset();
        if Method = 'Rec' then
            Row."Code" := CopyStr(Target, 1, 10);
        if Used then
            case Method of
                'First':
                    Ret := Format(P.FindFirstField(P.Descr, Target));
                'Next':
                    Ret := Format(P.FindNextField(P.Descr, Target));
                'Prev':
                    Ret := Format(P.FindPreviousField(P.Descr, Target));
                'Key':
                    Ret := Format(P.GoToKey(Target));
                'Rec':
                    Ret := Format(P.GoToRecord(Row));
                'Int':
                    Ret := Format(P.GoToKey(5));
            end
        else begin
            asserterror
            begin
                case Method of
                    'First':
                        P.FindFirstField(P.Descr, Target);
                    'Next':
                        P.FindNextField(P.Descr, Target);
                    'Prev':
                        P.FindPreviousField(P.Descr, Target);
                    'Key':
                        P.GoToKey(Target);
                    'Rec':
                        P.GoToRecord(Row);
                    'Int':
                        P.GoToKey(5);
                end;
                Error('noerr');
            end;
            Ret := GetLastErrorText() + '/' + GetLastErrorCode();
        end;
        Got := StrSubstNo('%1|%2|%3|%4', Ret, P."Code".Value(), P.Descr.Value(), Log.Get());
        if Got <> Expected then
            Error('%1', Got);
    end;

    [Test]
    procedure FindFirst_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|XG:A/a;XC:A/a;XG:C/c;XC:C/c;XG:D/d;XC:D/d;XG:A/a;XC:A/a;XG:C/c;XC:C/c;XG:D/d;XC:D/d;');
    end;

    [Test]
    procedure FindFirst_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'First', 'z', true, 'No|||XC:/;XC:/;');
    end;

    [Test]
    procedure FindFirst_Renamed_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', 'X', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|X|b|XG:A/a;XC:A/a;XG:C/c;XC:C/c;XG:D/d;XC:D/d;XG:X/b;XC:X/b;XG:A/a;XC:A/a;XG:C/c;XC:C/c;XG:D/d;XC:D/d;XG:X/b;XC:X/b;');
    end;

    [Test]
    procedure FindNext_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Next', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|XG:C/c;XC:C/c;XG:D/d;XC:D/d;XG:A/a;XC:A/a;XG:C/c;XC:C/c;XG:D/d;XC:D/d;');
    end;

    [Test]
    procedure FindNext_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'Next', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindNext_Renamed_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', 'X', 'Next', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|X|b|XG:C/c;XC:C/c;XG:D/d;XC:D/d;XG:X/b;XC:X/b;XG:A/a;XC:A/a;XG:C/c;XC:C/c;XG:D/d;XC:D/d;XG:X/b;XC:X/b;');
    end;

    [Test]
    procedure FindPrev_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Prev', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|XG:A/a;XC:A/a;XG:A/a;XC:A/a;XG:C/c;XC:C/c;XG:D/d;XC:D/d;');
    end;

    [Test]
    procedure FindPrev_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'Prev', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindPrev_Renamed_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', 'X', 'Prev', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|X|b|XG:A/a;XC:A/a;XG:A/a;XC:A/a;XG:C/c;XC:C/c;XG:D/d;XC:D/d;XG:X/b;XC:X/b;');
    end;

    [Test]
    procedure GoToKey_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Key', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|XG:A/a;XC:A/a;XG:C/c;XC:C/c;XG:D/d;XC:D/d;XG:A/a;XC:A/a;XG:C/c;XC:C/c;XG:D/d;XC:D/d;');
    end;

    [Test]
    procedure GoToKey_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'Key', 'ZZ', true, 'No|||XC:/;XC:/;');
    end;

    [Test]
    procedure GoToKey_Renamed_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', 'X', 'Key', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|X|b|XG:A/a;XC:A/a;XG:C/c;XC:C/c;XG:D/d;XC:D/d;XG:X/b;XC:X/b;XG:A/a;XC:A/a;XG:C/c;XC:C/c;XG:D/d;XC:D/d;XG:X/b;XC:X/b;');
    end;

    [Test]
    procedure GoToRecord_Deleted_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Rec', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|XG:A/a;XC:A/a;XG:C/c;XC:C/c;XG:D/d;XC:D/d;XG:A/a;XC:A/a;XG:C/c;XC:C/c;XG:D/d;XC:D/d;');
    end;

    [Test]
    procedure GoToRecord_Deleted_Only_NoSuchRow_Used()
    begin
        Cell('A', 'A', '', 'Rec', 'ZZ', true, 'No|||XC:/;XC:/;');
    end;

    [Test]
    procedure GoToRecord_Renamed_Mid_NoSuchRow_Stmt()
    begin
        Cell('A,B,C,D', 'B', 'X', 'Rec', 'ZZ', false, 'The row does not exist on the TestPage./TestRowNotFound|X|b|XG:A/a;XC:A/a;XG:C/c;XC:C/c;XG:D/d;XC:D/d;XG:X/b;XC:X/b;XG:A/a;XC:A/a;XG:C/c;XC:C/c;XG:D/d;XC:D/d;XG:X/b;XC:X/b;');
    end;

    [Test]
    procedure GoToKey_Lowercase_Deleted_Mid_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Key', 'zz', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|XG:A/a;XC:A/a;XG:C/c;XC:C/c;XG:D/d;XC:D/d;XG:A/a;XC:A/a;XG:C/c;XC:C/c;XG:D/d;XC:D/d;');
    end;

    [Test]
    procedure GoToKey_OwnLowercase_Deleted_Mid_Used()
    begin
        Cell('A,B,C,D', 'B', '', 'Key', 'b', true, 'No|D|d|XG:A/a;XC:A/a;XG:C/c;XC:C/c;XG:D/d;XC:D/d;XG:A/a;XC:A/a;XG:C/c;XC:C/c;XG:D/d;XC:D/d;');
    end;

    [Test]
    procedure GoToKey_Integer_Deleted_Mid_Stmt()
    begin
        Cell('A,B,C,D', 'B', '', 'Int', '', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|XG:A/a;XC:A/a;XG:C/c;XC:C/c;XG:D/d;XC:D/d;XG:A/a;XC:A/a;XG:C/c;XC:C/c;XG:D/d;XC:D/d;');
    end;

    [Test]
    procedure GoToKey_Lowercase_Kept_Mid_Used()
    begin
        Cell('A,B,C,D', 'B', 'B', 'Key', 'zz', true, 'No|B|b|XG:A/a;XC:A/a;XG:B/b;XC:B/b;XG:C/c;XC:C/c;XG:D/d;XC:D/d;XG:A/a;XC:A/a;XG:B/b;XC:B/b;');
    end;

    [Test]
    procedure GoToKey_Lowercase_Kept_Mid_Stmt()
    begin
        Cell('A,B,C,D', 'B', 'B', 'Key', 'zz', false, 'The row does not exist on the TestPage./TestRowNotFound|B|b|XG:A/a;XC:A/a;XG:B/b;XC:B/b;XG:C/c;XC:C/c;XG:D/d;XC:D/d;XG:A/a;XC:A/a;XG:B/b;XC:B/b;');
    end;

    [Test]
    procedure GoToKey_Integer_Kept_Mid_Used()
    begin
        Cell('A,B,C,D', 'B', 'B', 'Int', '', true, 'No|B|b|XG:A/a;XC:A/a;XG:B/b;XC:B/b;XG:C/c;XC:C/c;XG:D/d;XC:D/d;XG:A/a;XC:A/a;XG:B/b;XC:B/b;');
    end;

    [Test]
    procedure GoToKey_Integer_Kept_Mid_Stmt()
    begin
        Cell('A,B,C,D', 'B', 'B', 'Int', '', false, 'The row does not exist on the TestPage./TestRowNotFound|B|b|XG:A/a;XC:A/a;XG:B/b;XC:B/b;XG:C/c;XC:C/c;XG:D/d;XC:D/d;XG:A/a;XC:A/a;XG:B/b;XC:B/b;');
    end;
}
