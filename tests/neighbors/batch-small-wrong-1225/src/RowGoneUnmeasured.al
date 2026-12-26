page 78996 "NBZ OpenCard"
{
    PageType = Card;
    SourceTable = "NBZ Row";
    layout
    {
        area(Content)
        {
            field("Code"; Rec."Code") { ApplicationArea = All; }
            field(Descr; Rec.Descr) { ApplicationArea = All; }
        }
    }

    trigger OnOpenPage()
    var
        Log: Codeunit "NBZ Log";
    begin
        Log.Add('O:');
    end;
}

page 78997 "NBZ Doc"
{
    PageType = Document;
    SourceTable = "NBZ Row";
    layout
    {
        area(Content)
        {
            field("Code"; Rec."Code") { ApplicationArea = All; }
            field(Descr; Rec.Descr) { ApplicationArea = All; }
        }
    }
}

codeunit 78968 "NBZ Gone Kept TP"
{
    // The page: a card with a part that declares the two row triggers. No BC cell measured this page with its row gone (al-runner issue 11846). The runner's
    // answer is not proven here: the expected value is the answer the main branch gives, or its refusal, and it stays until BC is measured.
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Cell(At: Text; NewKey: Text; Method: Text; Target: Text; Used: Boolean; Expected: Text)
    var
        Row: Record "NBZ Row";
        Data: Codeunit "NBZ Row Gone Data";
        Log: Codeunit "NBZ Log";
        P: TestPage "NBZ TPartCard";
        Ret: Text;
        Got: Text;
    begin
        Data.Rows('A,B,C,D');
        P.OpenEdit();
        P.GoToKey(At);
        if NewKey = 'HIDE' then begin
            Row.Get(At);
            Row.Descr := 'hidden';
            Row.Modify();
            Commit();
        end else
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
                'Key', 'Low':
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
                    'Key', 'Low':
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
            Error('GOT|%1', Got);
    end;

    [Test]
    procedure FindFirst_Deleted_Used()
    begin
        Cell('B', '', 'First', 'z', true, 'No|D|d|');
    end;

    [Test]
    procedure FindFirst_Deleted_Stmt()
    begin
        Cell('B', '', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;

    [Test]
    procedure FindFirst_Deleted_FirstRow_Used()
    begin
        Cell('A', '', 'First', 'z', true, 'No|D|d|');
    end;

    [Test]
    procedure FindFirst_Deleted_FirstRow_Stmt()
    begin
        Cell('A', '', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;

    [Test]
    procedure FindFirst_Deleted_LastRow_Used()
    begin
        Cell('D', '', 'First', 'z', true, 'No|C|c|');
    end;

    [Test]
    procedure FindFirst_Deleted_LastRow_Stmt()
    begin
        Cell('D', '', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|C|c|');
    end;

    [Test]
    procedure FindNext_Deleted_Used()
    begin
        Cell('B', '', 'Next', 'z', true, 'No|D|d|');
    end;

    [Test]
    procedure FindNext_Deleted_Stmt()
    begin
        Cell('B', '', 'Next', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;

    [Test]
    procedure FindNext_Deleted_FirstRow_Used()
    begin
        Cell('A', '', 'Next', 'z', true, 'No|D|d|');
    end;

    [Test]
    procedure FindNext_Deleted_FirstRow_Stmt()
    begin
        Cell('A', '', 'Next', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;

    [Test]
    procedure FindNext_Deleted_LastRow_Used()
    begin
        Cell('D', '', 'Next', 'z', true, 'No|D|d|');
    end;

    [Test]
    procedure FindNext_Deleted_LastRow_Stmt()
    begin
        Cell('D', '', 'Next', 'z', false, 'noerr/Dialog|D|d|');
    end;

    [Test]
    procedure FindPrevious_Deleted_Used()
    begin
        Cell('B', '', 'Prev', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindPrevious_Deleted_Stmt()
    begin
        Cell('B', '', 'Prev', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|A|a|');
    end;

    [Test]
    procedure FindPrevious_Deleted_FirstRow_Used()
    begin
        Cell('A', '', 'Prev', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindPrevious_Deleted_FirstRow_Stmt()
    begin
        Cell('A', '', 'Prev', 'z', false, 'noerr/Dialog|A|a|');
    end;

    [Test]
    procedure FindPrevious_Deleted_LastRow_Used()
    begin
        Cell('D', '', 'Prev', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindPrevious_Deleted_LastRow_Stmt()
    begin
        Cell('D', '', 'Prev', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|A|a|');
    end;

    [Test]
    procedure GoToKey_Deleted_Used()
    begin
        Cell('B', '', 'Key', 'ZZ', true, 'No|B|b|');
    end;

    [Test]
    procedure GoToKey_Deleted_Stmt()
    begin
        Cell('B', '', 'Key', 'ZZ', false, 'refused');
    end;

    [Test]
    procedure GoToRecord_Deleted_Used()
    begin
        Cell('B', '', 'Rec', 'ZZ', true, 'No|B|b|');
    end;

    [Test]
    procedure GoToRecord_Deleted_Stmt()
    begin
        Cell('B', '', 'Rec', 'ZZ', false, 'refused');
    end;

    [Test]
    procedure GoToKey_Lowercase_Deleted_Used()
    begin
        Cell('B', '', 'Low', 'zz', true, 'No|B|b|');
    end;

    [Test]
    procedure GoToKey_Lowercase_Deleted_Stmt()
    begin
        Cell('B', '', 'Low', 'zz', false, 'refused');
    end;

    [Test]
    procedure GoToKey_Integer_Deleted_Used()
    begin
        Cell('B', '', 'Int', '', true, 'No|B|b|');
    end;

    [Test]
    procedure GoToKey_Integer_Deleted_Stmt()
    begin
        Cell('B', '', 'Int', '', false, 'refused');
    end;

    [Test]
    procedure FindFirst_Renamed_Used()
    begin
        Cell('B', 'E', 'First', 'z', true, 'No|E|b|');
    end;

    [Test]
    procedure FindFirst_Renamed_Stmt()
    begin
        Cell('B', 'E', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|E|b|');
    end;

    [Test]
    procedure FindFirst_Renamed_FirstRow_Used()
    begin
        Cell('A', 'E', 'First', 'z', true, 'No|E|a|');
    end;

    [Test]
    procedure FindFirst_Renamed_FirstRow_Stmt()
    begin
        Cell('A', 'E', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|E|a|');
    end;

    [Test]
    procedure FindFirst_Renamed_LastRow_Used()
    begin
        Cell('D', 'E', 'First', 'z', true, 'No|E|d|');
    end;

    [Test]
    procedure FindFirst_Renamed_LastRow_Stmt()
    begin
        Cell('D', 'E', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|E|d|');
    end;

    [Test]
    procedure FindNext_Renamed_Used()
    begin
        Cell('B', 'E', 'Next', 'z', true, 'No|E|b|');
    end;

    [Test]
    procedure FindNext_Renamed_Stmt()
    begin
        Cell('B', 'E', 'Next', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|E|b|');
    end;

    [Test]
    procedure FindNext_Renamed_FirstRow_Used()
    begin
        Cell('A', 'E', 'Next', 'z', true, 'No|E|a|');
    end;

    [Test]
    procedure FindNext_Renamed_FirstRow_Stmt()
    begin
        Cell('A', 'E', 'Next', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|E|a|');
    end;

    [Test]
    procedure FindNext_Renamed_LastRow_Used()
    begin
        Cell('D', 'E', 'Next', 'z', true, 'No|E|d|');
    end;

    [Test]
    procedure FindNext_Renamed_LastRow_Stmt()
    begin
        Cell('D', 'E', 'Next', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|E|d|');
    end;

    [Test]
    procedure FindPrevious_Renamed_Used()
    begin
        Cell('B', 'E', 'Prev', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindPrevious_Renamed_Stmt()
    begin
        Cell('B', 'E', 'Prev', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|A|a|');
    end;

    [Test]
    procedure FindPrevious_Renamed_FirstRow_Used()
    begin
        Cell('A', 'E', 'Prev', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindPrevious_Renamed_FirstRow_Stmt()
    begin
        Cell('A', 'E', 'Prev', 'z', false, 'noerr/Dialog|A|a|');
    end;

    [Test]
    procedure FindPrevious_Renamed_LastRow_Used()
    begin
        Cell('D', 'E', 'Prev', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindPrevious_Renamed_LastRow_Stmt()
    begin
        Cell('D', 'E', 'Prev', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|A|a|');
    end;

    [Test]
    procedure GoToKey_Renamed_Used()
    begin
        Cell('B', 'E', 'Key', 'ZZ', true, 'No|B|b|');
    end;

    [Test]
    procedure GoToKey_Renamed_Stmt()
    begin
        Cell('B', 'E', 'Key', 'ZZ', false, 'refused');
    end;

    [Test]
    procedure GoToRecord_Renamed_Used()
    begin
        Cell('B', 'E', 'Rec', 'ZZ', true, 'No|B|b|');
    end;

    [Test]
    procedure GoToRecord_Renamed_Stmt()
    begin
        Cell('B', 'E', 'Rec', 'ZZ', false, 'refused');
    end;

    [Test]
    procedure GoToKey_Lowercase_Renamed_Used()
    begin
        Cell('B', 'E', 'Low', 'zz', true, 'No|B|b|');
    end;

    [Test]
    procedure GoToKey_Lowercase_Renamed_Stmt()
    begin
        Cell('B', 'E', 'Low', 'zz', false, 'refused');
    end;

    [Test]
    procedure GoToKey_Integer_Renamed_Used()
    begin
        Cell('B', 'E', 'Int', '', true, 'No|B|b|');
    end;

    [Test]
    procedure GoToKey_Integer_Renamed_Stmt()
    begin
        Cell('B', 'E', 'Int', '', false, 'refused');
    end;
}

codeunit 78969 "NBZ Gone Kept NM"
{
    // The page: a card without triggers opened with OpenNew. No BC cell measured this page with its row gone (al-runner issue 11846). The runner's
    // answer is not proven here: the expected value is the answer the main branch gives, or its refusal, and it stays until BC is measured.
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Cell(At: Text; NewKey: Text; Method: Text; Target: Text; Used: Boolean; Expected: Text)
    var
        Row: Record "NBZ Row";
        Data: Codeunit "NBZ Row Gone Data";
        Log: Codeunit "NBZ Log";
        P: TestPage "NBZ Card";
        Ret: Text;
        Got: Text;
    begin
        Data.Rows('A,B,C,D');
        P.OpenNew();
        P.GoToKey(At);
        if NewKey = 'HIDE' then begin
            Row.Get(At);
            Row.Descr := 'hidden';
            Row.Modify();
            Commit();
        end else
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
                'Key', 'Low':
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
                    'Key', 'Low':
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
            Error('GOT|%1', Got);
    end;

    [Test]
    procedure FindFirst_Deleted_Used()
    begin
        Cell('B', '', 'First', 'z', true, 'No|D|d|');
    end;

    [Test]
    procedure FindFirst_Deleted_Stmt()
    begin
        Cell('B', '', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;

    [Test]
    procedure FindFirst_Deleted_FirstRow_Used()
    begin
        Cell('A', '', 'First', 'z', true, 'No|D|d|');
    end;

    [Test]
    procedure FindFirst_Deleted_FirstRow_Stmt()
    begin
        Cell('A', '', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;

    [Test]
    procedure FindFirst_Deleted_LastRow_Used()
    begin
        Cell('D', '', 'First', 'z', true, 'No|C|c|');
    end;

    [Test]
    procedure FindFirst_Deleted_LastRow_Stmt()
    begin
        Cell('D', '', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|C|c|');
    end;

    [Test]
    procedure FindNext_Deleted_Used()
    begin
        Cell('B', '', 'Next', 'z', true, 'No|D|d|');
    end;

    [Test]
    procedure FindNext_Deleted_Stmt()
    begin
        Cell('B', '', 'Next', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;

    [Test]
    procedure FindNext_Deleted_FirstRow_Used()
    begin
        Cell('A', '', 'Next', 'z', true, 'No|D|d|');
    end;

    [Test]
    procedure FindNext_Deleted_FirstRow_Stmt()
    begin
        Cell('A', '', 'Next', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;

    [Test]
    procedure FindNext_Deleted_LastRow_Used()
    begin
        Cell('D', '', 'Next', 'z', true, 'No|D|d|');
    end;

    [Test]
    procedure FindNext_Deleted_LastRow_Stmt()
    begin
        Cell('D', '', 'Next', 'z', false, 'noerr/Dialog|D|d|');
    end;

    [Test]
    procedure FindPrevious_Deleted_Used()
    begin
        Cell('B', '', 'Prev', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindPrevious_Deleted_Stmt()
    begin
        Cell('B', '', 'Prev', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|A|a|');
    end;

    [Test]
    procedure FindPrevious_Deleted_FirstRow_Used()
    begin
        Cell('A', '', 'Prev', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindPrevious_Deleted_FirstRow_Stmt()
    begin
        Cell('A', '', 'Prev', 'z', false, 'noerr/Dialog|A|a|');
    end;

    [Test]
    procedure FindPrevious_Deleted_LastRow_Used()
    begin
        Cell('D', '', 'Prev', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindPrevious_Deleted_LastRow_Stmt()
    begin
        Cell('D', '', 'Prev', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|A|a|');
    end;

    [Test]
    procedure GoToKey_Deleted_Used()
    begin
        Cell('B', '', 'Key', 'ZZ', true, 'No|B|b|');
    end;

    [Test]
    procedure GoToKey_Deleted_Stmt()
    begin
        Cell('B', '', 'Key', 'ZZ', false, 'refused');
    end;

    [Test]
    procedure GoToRecord_Deleted_Used()
    begin
        Cell('B', '', 'Rec', 'ZZ', true, 'No|B|b|');
    end;

    [Test]
    procedure GoToRecord_Deleted_Stmt()
    begin
        Cell('B', '', 'Rec', 'ZZ', false, 'refused');
    end;

    [Test]
    procedure GoToKey_Lowercase_Deleted_Used()
    begin
        Cell('B', '', 'Low', 'zz', true, 'No|B|b|');
    end;

    [Test]
    procedure GoToKey_Lowercase_Deleted_Stmt()
    begin
        Cell('B', '', 'Low', 'zz', false, 'refused');
    end;

    [Test]
    procedure GoToKey_Integer_Deleted_Used()
    begin
        Cell('B', '', 'Int', '', true, 'No|B|b|');
    end;

    [Test]
    procedure GoToKey_Integer_Deleted_Stmt()
    begin
        Cell('B', '', 'Int', '', false, 'refused');
    end;

    [Test]
    procedure FindFirst_Renamed_Used()
    begin
        Cell('B', 'E', 'First', 'z', true, 'No|E|b|');
    end;

    [Test]
    procedure FindFirst_Renamed_Stmt()
    begin
        Cell('B', 'E', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|E|b|');
    end;

    [Test]
    procedure FindFirst_Renamed_FirstRow_Used()
    begin
        Cell('A', 'E', 'First', 'z', true, 'No|E|a|');
    end;

    [Test]
    procedure FindFirst_Renamed_FirstRow_Stmt()
    begin
        Cell('A', 'E', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|E|a|');
    end;

    [Test]
    procedure FindFirst_Renamed_LastRow_Used()
    begin
        Cell('D', 'E', 'First', 'z', true, 'No|E|d|');
    end;

    [Test]
    procedure FindFirst_Renamed_LastRow_Stmt()
    begin
        Cell('D', 'E', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|E|d|');
    end;

    [Test]
    procedure FindNext_Renamed_Used()
    begin
        Cell('B', 'E', 'Next', 'z', true, 'No|E|b|');
    end;

    [Test]
    procedure FindNext_Renamed_Stmt()
    begin
        Cell('B', 'E', 'Next', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|E|b|');
    end;

    [Test]
    procedure FindNext_Renamed_FirstRow_Used()
    begin
        Cell('A', 'E', 'Next', 'z', true, 'No|E|a|');
    end;

    [Test]
    procedure FindNext_Renamed_FirstRow_Stmt()
    begin
        Cell('A', 'E', 'Next', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|E|a|');
    end;

    [Test]
    procedure FindNext_Renamed_LastRow_Used()
    begin
        Cell('D', 'E', 'Next', 'z', true, 'No|E|d|');
    end;

    [Test]
    procedure FindNext_Renamed_LastRow_Stmt()
    begin
        Cell('D', 'E', 'Next', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|E|d|');
    end;

    [Test]
    procedure FindPrevious_Renamed_Used()
    begin
        Cell('B', 'E', 'Prev', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindPrevious_Renamed_Stmt()
    begin
        Cell('B', 'E', 'Prev', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|A|a|');
    end;

    [Test]
    procedure FindPrevious_Renamed_FirstRow_Used()
    begin
        Cell('A', 'E', 'Prev', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindPrevious_Renamed_FirstRow_Stmt()
    begin
        Cell('A', 'E', 'Prev', 'z', false, 'noerr/Dialog|A|a|');
    end;

    [Test]
    procedure FindPrevious_Renamed_LastRow_Used()
    begin
        Cell('D', 'E', 'Prev', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindPrevious_Renamed_LastRow_Stmt()
    begin
        Cell('D', 'E', 'Prev', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|A|a|');
    end;

    [Test]
    procedure GoToKey_Renamed_Used()
    begin
        Cell('B', 'E', 'Key', 'ZZ', true, 'No|B|b|');
    end;

    [Test]
    procedure GoToKey_Renamed_Stmt()
    begin
        Cell('B', 'E', 'Key', 'ZZ', false, 'refused');
    end;

    [Test]
    procedure GoToRecord_Renamed_Used()
    begin
        Cell('B', 'E', 'Rec', 'ZZ', true, 'No|B|b|');
    end;

    [Test]
    procedure GoToRecord_Renamed_Stmt()
    begin
        Cell('B', 'E', 'Rec', 'ZZ', false, 'refused');
    end;

    [Test]
    procedure GoToKey_Lowercase_Renamed_Used()
    begin
        Cell('B', 'E', 'Low', 'zz', true, 'No|B|b|');
    end;

    [Test]
    procedure GoToKey_Lowercase_Renamed_Stmt()
    begin
        Cell('B', 'E', 'Low', 'zz', false, 'refused');
    end;

    [Test]
    procedure GoToKey_Integer_Renamed_Used()
    begin
        Cell('B', 'E', 'Int', '', true, 'No|B|b|');
    end;

    [Test]
    procedure GoToKey_Integer_Renamed_Stmt()
    begin
        Cell('B', 'E', 'Int', '', false, 'refused');
    end;
}

codeunit 78970 "NBZ Gone Kept OP"
{
    // The page: a card that declares OnOpenPage. No BC cell measured this page with its row gone (al-runner issue 11846). The runner's
    // answer is not proven here: the expected value is the answer the main branch gives, or its refusal, and it stays until BC is measured.
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Cell(At: Text; NewKey: Text; Method: Text; Target: Text; Used: Boolean; Expected: Text)
    var
        Row: Record "NBZ Row";
        Data: Codeunit "NBZ Row Gone Data";
        Log: Codeunit "NBZ Log";
        P: TestPage "NBZ OpenCard";
        Ret: Text;
        Got: Text;
    begin
        Data.Rows('A,B,C,D');
        P.OpenEdit();
        P.GoToKey(At);
        if NewKey = 'HIDE' then begin
            Row.Get(At);
            Row.Descr := 'hidden';
            Row.Modify();
            Commit();
        end else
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
                'Key', 'Low':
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
                    'Key', 'Low':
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
            Error('GOT|%1', Got);
    end;

    [Test]
    procedure FindFirst_Deleted_Used()
    begin
        Cell('B', '', 'First', 'z', true, 'No|D|d|');
    end;

    [Test]
    procedure FindFirst_Deleted_Stmt()
    begin
        Cell('B', '', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;

    [Test]
    procedure FindFirst_Deleted_FirstRow_Used()
    begin
        Cell('A', '', 'First', 'z', true, 'No|D|d|');
    end;

    [Test]
    procedure FindFirst_Deleted_FirstRow_Stmt()
    begin
        Cell('A', '', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;

    [Test]
    procedure FindFirst_Deleted_LastRow_Used()
    begin
        Cell('D', '', 'First', 'z', true, 'No|C|c|');
    end;

    [Test]
    procedure FindFirst_Deleted_LastRow_Stmt()
    begin
        Cell('D', '', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|C|c|');
    end;

    [Test]
    procedure FindNext_Deleted_Used()
    begin
        Cell('B', '', 'Next', 'z', true, 'No|D|d|');
    end;

    [Test]
    procedure FindNext_Deleted_Stmt()
    begin
        Cell('B', '', 'Next', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;

    [Test]
    procedure FindNext_Deleted_FirstRow_Used()
    begin
        Cell('A', '', 'Next', 'z', true, 'No|D|d|');
    end;

    [Test]
    procedure FindNext_Deleted_FirstRow_Stmt()
    begin
        Cell('A', '', 'Next', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;

    [Test]
    procedure FindNext_Deleted_LastRow_Used()
    begin
        Cell('D', '', 'Next', 'z', true, 'No|D|d|');
    end;

    [Test]
    procedure FindNext_Deleted_LastRow_Stmt()
    begin
        Cell('D', '', 'Next', 'z', false, 'noerr/Dialog|D|d|');
    end;

    [Test]
    procedure FindPrevious_Deleted_Used()
    begin
        Cell('B', '', 'Prev', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindPrevious_Deleted_Stmt()
    begin
        Cell('B', '', 'Prev', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|A|a|');
    end;

    [Test]
    procedure FindPrevious_Deleted_FirstRow_Used()
    begin
        Cell('A', '', 'Prev', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindPrevious_Deleted_FirstRow_Stmt()
    begin
        Cell('A', '', 'Prev', 'z', false, 'noerr/Dialog|A|a|');
    end;

    [Test]
    procedure FindPrevious_Deleted_LastRow_Used()
    begin
        Cell('D', '', 'Prev', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindPrevious_Deleted_LastRow_Stmt()
    begin
        Cell('D', '', 'Prev', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|A|a|');
    end;

    [Test]
    procedure GoToKey_Deleted_Used()
    begin
        Cell('B', '', 'Key', 'ZZ', true, 'No|B|b|');
    end;

    [Test]
    procedure GoToKey_Deleted_Stmt()
    begin
        Cell('B', '', 'Key', 'ZZ', false, 'refused');
    end;

    [Test]
    procedure GoToRecord_Deleted_Used()
    begin
        Cell('B', '', 'Rec', 'ZZ', true, 'No|B|b|');
    end;

    [Test]
    procedure GoToRecord_Deleted_Stmt()
    begin
        Cell('B', '', 'Rec', 'ZZ', false, 'refused');
    end;

    [Test]
    procedure GoToKey_Lowercase_Deleted_Used()
    begin
        Cell('B', '', 'Low', 'zz', true, 'No|B|b|');
    end;

    [Test]
    procedure GoToKey_Lowercase_Deleted_Stmt()
    begin
        Cell('B', '', 'Low', 'zz', false, 'refused');
    end;

    [Test]
    procedure GoToKey_Integer_Deleted_Used()
    begin
        Cell('B', '', 'Int', '', true, 'No|B|b|');
    end;

    [Test]
    procedure GoToKey_Integer_Deleted_Stmt()
    begin
        Cell('B', '', 'Int', '', false, 'refused');
    end;

    [Test]
    procedure FindFirst_Renamed_Used()
    begin
        Cell('B', 'E', 'First', 'z', true, 'No|E|b|');
    end;

    [Test]
    procedure FindFirst_Renamed_Stmt()
    begin
        Cell('B', 'E', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|E|b|');
    end;

    [Test]
    procedure FindFirst_Renamed_FirstRow_Used()
    begin
        Cell('A', 'E', 'First', 'z', true, 'No|E|a|');
    end;

    [Test]
    procedure FindFirst_Renamed_FirstRow_Stmt()
    begin
        Cell('A', 'E', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|E|a|');
    end;

    [Test]
    procedure FindFirst_Renamed_LastRow_Used()
    begin
        Cell('D', 'E', 'First', 'z', true, 'No|E|d|');
    end;

    [Test]
    procedure FindFirst_Renamed_LastRow_Stmt()
    begin
        Cell('D', 'E', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|E|d|');
    end;

    [Test]
    procedure FindNext_Renamed_Used()
    begin
        Cell('B', 'E', 'Next', 'z', true, 'No|E|b|');
    end;

    [Test]
    procedure FindNext_Renamed_Stmt()
    begin
        Cell('B', 'E', 'Next', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|E|b|');
    end;

    [Test]
    procedure FindNext_Renamed_FirstRow_Used()
    begin
        Cell('A', 'E', 'Next', 'z', true, 'No|E|a|');
    end;

    [Test]
    procedure FindNext_Renamed_FirstRow_Stmt()
    begin
        Cell('A', 'E', 'Next', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|E|a|');
    end;

    [Test]
    procedure FindNext_Renamed_LastRow_Used()
    begin
        Cell('D', 'E', 'Next', 'z', true, 'No|E|d|');
    end;

    [Test]
    procedure FindNext_Renamed_LastRow_Stmt()
    begin
        Cell('D', 'E', 'Next', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|E|d|');
    end;

    [Test]
    procedure FindPrevious_Renamed_Used()
    begin
        Cell('B', 'E', 'Prev', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindPrevious_Renamed_Stmt()
    begin
        Cell('B', 'E', 'Prev', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|A|a|');
    end;

    [Test]
    procedure FindPrevious_Renamed_FirstRow_Used()
    begin
        Cell('A', 'E', 'Prev', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindPrevious_Renamed_FirstRow_Stmt()
    begin
        Cell('A', 'E', 'Prev', 'z', false, 'noerr/Dialog|A|a|');
    end;

    [Test]
    procedure FindPrevious_Renamed_LastRow_Used()
    begin
        Cell('D', 'E', 'Prev', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindPrevious_Renamed_LastRow_Stmt()
    begin
        Cell('D', 'E', 'Prev', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|A|a|');
    end;

    [Test]
    procedure GoToKey_Renamed_Used()
    begin
        Cell('B', 'E', 'Key', 'ZZ', true, 'No|B|b|');
    end;

    [Test]
    procedure GoToKey_Renamed_Stmt()
    begin
        Cell('B', 'E', 'Key', 'ZZ', false, 'refused');
    end;

    [Test]
    procedure GoToRecord_Renamed_Used()
    begin
        Cell('B', 'E', 'Rec', 'ZZ', true, 'No|B|b|');
    end;

    [Test]
    procedure GoToRecord_Renamed_Stmt()
    begin
        Cell('B', 'E', 'Rec', 'ZZ', false, 'refused');
    end;

    [Test]
    procedure GoToKey_Lowercase_Renamed_Used()
    begin
        Cell('B', 'E', 'Low', 'zz', true, 'No|B|b|');
    end;

    [Test]
    procedure GoToKey_Lowercase_Renamed_Stmt()
    begin
        Cell('B', 'E', 'Low', 'zz', false, 'refused');
    end;

    [Test]
    procedure GoToKey_Integer_Renamed_Used()
    begin
        Cell('B', 'E', 'Int', '', true, 'No|B|b|');
    end;

    [Test]
    procedure GoToKey_Integer_Renamed_Stmt()
    begin
        Cell('B', 'E', 'Int', '', false, 'refused');
    end;
}

codeunit 78971 "NBZ Gone Kept DO"
{
    // The page: a Document page. No BC cell measured this page with its row gone (al-runner issue 11846). The runner's
    // answer is not proven here: the expected value is the answer the main branch gives, or its refusal, and it stays until BC is measured.
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Cell(At: Text; NewKey: Text; Method: Text; Target: Text; Used: Boolean; Expected: Text)
    var
        Row: Record "NBZ Row";
        Data: Codeunit "NBZ Row Gone Data";
        Log: Codeunit "NBZ Log";
        P: TestPage "NBZ Doc";
        Ret: Text;
        Got: Text;
    begin
        Data.Rows('A,B,C,D');
        P.OpenEdit();
        P.GoToKey(At);
        if NewKey = 'HIDE' then begin
            Row.Get(At);
            Row.Descr := 'hidden';
            Row.Modify();
            Commit();
        end else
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
                'Key', 'Low':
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
                    'Key', 'Low':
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
            Error('GOT|%1', Got);
    end;

    [Test]
    procedure FindFirst_Deleted_Used()
    begin
        Cell('B', '', 'First', 'z', true, 'No|D|d|');
    end;

    [Test]
    procedure FindFirst_Deleted_Stmt()
    begin
        Cell('B', '', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;

    [Test]
    procedure FindFirst_Deleted_FirstRow_Used()
    begin
        Cell('A', '', 'First', 'z', true, 'No|D|d|');
    end;

    [Test]
    procedure FindFirst_Deleted_FirstRow_Stmt()
    begin
        Cell('A', '', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;

    [Test]
    procedure FindFirst_Deleted_LastRow_Used()
    begin
        Cell('D', '', 'First', 'z', true, 'No|C|c|');
    end;

    [Test]
    procedure FindFirst_Deleted_LastRow_Stmt()
    begin
        Cell('D', '', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|C|c|');
    end;

    [Test]
    procedure FindNext_Deleted_Used()
    begin
        Cell('B', '', 'Next', 'z', true, 'No|D|d|');
    end;

    [Test]
    procedure FindNext_Deleted_Stmt()
    begin
        Cell('B', '', 'Next', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;

    [Test]
    procedure FindNext_Deleted_FirstRow_Used()
    begin
        Cell('A', '', 'Next', 'z', true, 'No|D|d|');
    end;

    [Test]
    procedure FindNext_Deleted_FirstRow_Stmt()
    begin
        Cell('A', '', 'Next', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;

    [Test]
    procedure FindNext_Deleted_LastRow_Used()
    begin
        Cell('D', '', 'Next', 'z', true, 'No|D|d|');
    end;

    [Test]
    procedure FindNext_Deleted_LastRow_Stmt()
    begin
        Cell('D', '', 'Next', 'z', false, 'noerr/Dialog|D|d|');
    end;

    [Test]
    procedure FindPrevious_Deleted_Used()
    begin
        Cell('B', '', 'Prev', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindPrevious_Deleted_Stmt()
    begin
        Cell('B', '', 'Prev', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|A|a|');
    end;

    [Test]
    procedure FindPrevious_Deleted_FirstRow_Used()
    begin
        Cell('A', '', 'Prev', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindPrevious_Deleted_FirstRow_Stmt()
    begin
        Cell('A', '', 'Prev', 'z', false, 'noerr/Dialog|A|a|');
    end;

    [Test]
    procedure FindPrevious_Deleted_LastRow_Used()
    begin
        Cell('D', '', 'Prev', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindPrevious_Deleted_LastRow_Stmt()
    begin
        Cell('D', '', 'Prev', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|A|a|');
    end;

    [Test]
    procedure GoToKey_Deleted_Used()
    begin
        Cell('B', '', 'Key', 'ZZ', true, 'No|B|b|');
    end;

    [Test]
    procedure GoToKey_Deleted_Stmt()
    begin
        Cell('B', '', 'Key', 'ZZ', false, 'refused');
    end;

    [Test]
    procedure GoToRecord_Deleted_Used()
    begin
        Cell('B', '', 'Rec', 'ZZ', true, 'No|B|b|');
    end;

    [Test]
    procedure GoToRecord_Deleted_Stmt()
    begin
        Cell('B', '', 'Rec', 'ZZ', false, 'refused');
    end;

    [Test]
    procedure GoToKey_Lowercase_Deleted_Used()
    begin
        Cell('B', '', 'Low', 'zz', true, 'No|B|b|');
    end;

    [Test]
    procedure GoToKey_Lowercase_Deleted_Stmt()
    begin
        Cell('B', '', 'Low', 'zz', false, 'refused');
    end;

    [Test]
    procedure GoToKey_Integer_Deleted_Used()
    begin
        Cell('B', '', 'Int', '', true, 'No|B|b|');
    end;

    [Test]
    procedure GoToKey_Integer_Deleted_Stmt()
    begin
        Cell('B', '', 'Int', '', false, 'refused');
    end;

    [Test]
    procedure FindFirst_Renamed_Used()
    begin
        Cell('B', 'E', 'First', 'z', true, 'No|E|b|');
    end;

    [Test]
    procedure FindFirst_Renamed_Stmt()
    begin
        Cell('B', 'E', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|E|b|');
    end;

    [Test]
    procedure FindFirst_Renamed_FirstRow_Used()
    begin
        Cell('A', 'E', 'First', 'z', true, 'No|E|a|');
    end;

    [Test]
    procedure FindFirst_Renamed_FirstRow_Stmt()
    begin
        Cell('A', 'E', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|E|a|');
    end;

    [Test]
    procedure FindFirst_Renamed_LastRow_Used()
    begin
        Cell('D', 'E', 'First', 'z', true, 'No|E|d|');
    end;

    [Test]
    procedure FindFirst_Renamed_LastRow_Stmt()
    begin
        Cell('D', 'E', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|E|d|');
    end;

    [Test]
    procedure FindNext_Renamed_Used()
    begin
        Cell('B', 'E', 'Next', 'z', true, 'No|E|b|');
    end;

    [Test]
    procedure FindNext_Renamed_Stmt()
    begin
        Cell('B', 'E', 'Next', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|E|b|');
    end;

    [Test]
    procedure FindNext_Renamed_FirstRow_Used()
    begin
        Cell('A', 'E', 'Next', 'z', true, 'No|E|a|');
    end;

    [Test]
    procedure FindNext_Renamed_FirstRow_Stmt()
    begin
        Cell('A', 'E', 'Next', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|E|a|');
    end;

    [Test]
    procedure FindNext_Renamed_LastRow_Used()
    begin
        Cell('D', 'E', 'Next', 'z', true, 'No|E|d|');
    end;

    [Test]
    procedure FindNext_Renamed_LastRow_Stmt()
    begin
        Cell('D', 'E', 'Next', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|E|d|');
    end;

    [Test]
    procedure FindPrevious_Renamed_Used()
    begin
        Cell('B', 'E', 'Prev', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindPrevious_Renamed_Stmt()
    begin
        Cell('B', 'E', 'Prev', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|A|a|');
    end;

    [Test]
    procedure FindPrevious_Renamed_FirstRow_Used()
    begin
        Cell('A', 'E', 'Prev', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindPrevious_Renamed_FirstRow_Stmt()
    begin
        Cell('A', 'E', 'Prev', 'z', false, 'noerr/Dialog|A|a|');
    end;

    [Test]
    procedure FindPrevious_Renamed_LastRow_Used()
    begin
        Cell('D', 'E', 'Prev', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindPrevious_Renamed_LastRow_Stmt()
    begin
        Cell('D', 'E', 'Prev', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|A|a|');
    end;

    [Test]
    procedure GoToKey_Renamed_Used()
    begin
        Cell('B', 'E', 'Key', 'ZZ', true, 'No|B|b|');
    end;

    [Test]
    procedure GoToKey_Renamed_Stmt()
    begin
        Cell('B', 'E', 'Key', 'ZZ', false, 'refused');
    end;

    [Test]
    procedure GoToRecord_Renamed_Used()
    begin
        Cell('B', 'E', 'Rec', 'ZZ', true, 'No|B|b|');
    end;

    [Test]
    procedure GoToRecord_Renamed_Stmt()
    begin
        Cell('B', 'E', 'Rec', 'ZZ', false, 'refused');
    end;

    [Test]
    procedure GoToKey_Lowercase_Renamed_Used()
    begin
        Cell('B', 'E', 'Low', 'zz', true, 'No|B|b|');
    end;

    [Test]
    procedure GoToKey_Lowercase_Renamed_Stmt()
    begin
        Cell('B', 'E', 'Low', 'zz', false, 'refused');
    end;

    [Test]
    procedure GoToKey_Integer_Renamed_Used()
    begin
        Cell('B', 'E', 'Int', '', true, 'No|B|b|');
    end;

    [Test]
    procedure GoToKey_Integer_Renamed_Stmt()
    begin
        Cell('B', 'E', 'Int', '', false, 'refused');
    end;
}

codeunit 78972 "NBZ Gone Kept HV"
{
    // The page: a card without triggers, the row stored but outside the filter of the page. No BC cell measured this page with its row gone (al-runner issue 11846). The runner's
    // answer is not proven here: the expected value is the answer the main branch gives, or its refusal, and it stays until BC is measured.
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Cell(At: Text; NewKey: Text; Method: Text; Target: Text; Used: Boolean; Expected: Text)
    var
        Row: Record "NBZ Row";
        Data: Codeunit "NBZ Row Gone Data";
        Log: Codeunit "NBZ Log";
        P: TestPage "NBZ Card";
        Ret: Text;
        Got: Text;
    begin
        Data.Rows('A,B,C,D');
        P.OpenEdit();
        P.Filter.SetFilter(Descr, '<>hidden');
        P.GoToKey(At);
        if NewKey = 'HIDE' then begin
            Row.Get(At);
            Row.Descr := 'hidden';
            Row.Modify();
            Commit();
        end else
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
                'Key', 'Low':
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
                    'Key', 'Low':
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
            Error('GOT|%1', Got);
    end;

    [Test]
    procedure FindFirst_OutsideView_Used()
    begin
        Cell('B', 'HIDE', 'First', 'z', true, 'No|D|d|');
    end;

    [Test]
    procedure FindFirst_OutsideView_Stmt()
    begin
        Cell('B', 'HIDE', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;

    [Test]
    procedure FindFirst_OutsideView_FirstRow_Used()
    begin
        Cell('A', 'HIDE', 'First', 'z', true, 'No|D|d|');
    end;

    [Test]
    procedure FindFirst_OutsideView_FirstRow_Stmt()
    begin
        Cell('A', 'HIDE', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;

    [Test]
    procedure FindFirst_OutsideView_LastRow_Used()
    begin
        Cell('D', 'HIDE', 'First', 'z', true, 'No|C|c|');
    end;

    [Test]
    procedure FindFirst_OutsideView_LastRow_Stmt()
    begin
        Cell('D', 'HIDE', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|C|c|');
    end;

    [Test]
    procedure FindNext_OutsideView_Used()
    begin
        Cell('B', 'HIDE', 'Next', 'z', true, 'No|D|d|');
    end;

    [Test]
    procedure FindNext_OutsideView_Stmt()
    begin
        Cell('B', 'HIDE', 'Next', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;

    [Test]
    procedure FindNext_OutsideView_FirstRow_Used()
    begin
        Cell('A', 'HIDE', 'Next', 'z', true, 'No|D|d|');
    end;

    [Test]
    procedure FindNext_OutsideView_FirstRow_Stmt()
    begin
        Cell('A', 'HIDE', 'Next', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|');
    end;

    [Test]
    procedure FindNext_OutsideView_LastRow_Used()
    begin
        Cell('D', 'HIDE', 'Next', 'z', true, 'No|D|d|');
    end;

    [Test]
    procedure FindNext_OutsideView_LastRow_Stmt()
    begin
        Cell('D', 'HIDE', 'Next', 'z', false, 'noerr/Dialog|D|d|');
    end;

    [Test]
    procedure FindPrevious_OutsideView_Used()
    begin
        Cell('B', 'HIDE', 'Prev', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindPrevious_OutsideView_Stmt()
    begin
        Cell('B', 'HIDE', 'Prev', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|A|a|');
    end;

    [Test]
    procedure FindPrevious_OutsideView_FirstRow_Used()
    begin
        Cell('A', 'HIDE', 'Prev', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindPrevious_OutsideView_FirstRow_Stmt()
    begin
        Cell('A', 'HIDE', 'Prev', 'z', false, 'noerr/Dialog|A|a|');
    end;

    [Test]
    procedure FindPrevious_OutsideView_LastRow_Used()
    begin
        Cell('D', 'HIDE', 'Prev', 'z', true, 'No|A|a|');
    end;

    [Test]
    procedure FindPrevious_OutsideView_LastRow_Stmt()
    begin
        Cell('D', 'HIDE', 'Prev', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|A|a|');
    end;

    [Test]
    procedure GoToKey_OutsideView_Used()
    begin
        Cell('B', 'HIDE', 'Key', 'ZZ', true, 'No|B|b|');
    end;

    [Test]
    procedure GoToKey_OutsideView_Stmt()
    begin
        Cell('B', 'HIDE', 'Key', 'ZZ', false, 'refused');
    end;

    [Test]
    procedure GoToRecord_OutsideView_Used()
    begin
        Cell('B', 'HIDE', 'Rec', 'ZZ', true, 'No|B|b|');
    end;

    [Test]
    procedure GoToRecord_OutsideView_Stmt()
    begin
        Cell('B', 'HIDE', 'Rec', 'ZZ', false, 'refused');
    end;

    [Test]
    procedure GoToKey_Lowercase_OutsideView_Used()
    begin
        Cell('B', 'HIDE', 'Low', 'zz', true, 'No|B|b|');
    end;

    [Test]
    procedure GoToKey_Lowercase_OutsideView_Stmt()
    begin
        Cell('B', 'HIDE', 'Low', 'zz', false, 'refused');
    end;

    [Test]
    procedure GoToKey_Integer_OutsideView_Used()
    begin
        Cell('B', 'HIDE', 'Int', '', true, 'No|B|b|');
    end;

    [Test]
    procedure GoToKey_Integer_OutsideView_Stmt()
    begin
        Cell('B', 'HIDE', 'Int', '', false, 'refused');
    end;
}

codeunit 78973 "NBZ Gone Kept HG"
{
    // The page: a card with its own two row triggers, the row stored but outside the filter of the page. No BC cell measured this page with its row gone (al-runner issue 11846). The runner's
    // answer is not proven here: the expected value is the answer the main branch gives, or its refusal, and it stays until BC is measured.
    Subtype = Test;
    TestPermissions = Disabled;

    local procedure Cell(At: Text; NewKey: Text; Method: Text; Target: Text; Used: Boolean; Expected: Text)
    var
        Row: Record "NBZ Row";
        Data: Codeunit "NBZ Row Gone Data";
        Log: Codeunit "NBZ GCard Log";
        P: TestPage "NBZ GCard";
        Ret: Text;
        Got: Text;
    begin
        Data.Rows('A,B,C,D');
        P.OpenEdit();
        P.Filter.SetFilter(Descr, '<>hidden');
        P.GoToKey(At);
        if NewKey = 'HIDE' then begin
            Row.Get(At);
            Row.Descr := 'hidden';
            Row.Modify();
            Commit();
        end else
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
                'Key', 'Low':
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
                    'Key', 'Low':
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
            Error('GOT|%1', Got);
    end;

    [Test]
    procedure FindFirst_OutsideView_Used()
    begin
        Cell('B', 'HIDE', 'First', 'z', true, 'No|D|d|G:A;C:A;G:C;C:C;G:D;C:D;G:A;C:A;G:C;C:C;G:D;C:D;G:A;C:A;G:C;C:C;G:D;C:D;');
    end;

    [Test]
    procedure FindFirst_OutsideView_Stmt()
    begin
        Cell('B', 'HIDE', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|G:A;C:A;G:C;C:C;G:D;C:D;G:A;C:A;G:C;C:C;G:D;C:D;G:A;C:A;G:C;C:C;G:D;C:D;');
    end;

    [Test]
    procedure FindFirst_OutsideView_FirstRow_Used()
    begin
        Cell('A', 'HIDE', 'First', 'z', true, 'No|D|d|G:B;C:B;G:C;C:C;G:D;C:D;G:B;C:B;G:C;C:C;G:D;C:D;G:B;C:B;G:C;C:C;G:D;C:D;');
    end;

    [Test]
    procedure FindFirst_OutsideView_FirstRow_Stmt()
    begin
        Cell('A', 'HIDE', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|G:B;C:B;G:C;C:C;G:D;C:D;G:B;C:B;G:C;C:C;G:D;C:D;G:B;C:B;G:C;C:C;G:D;C:D;');
    end;

    [Test]
    procedure FindFirst_OutsideView_LastRow_Used()
    begin
        Cell('D', 'HIDE', 'First', 'z', true, 'No|C|c|G:A;C:A;G:B;C:B;G:C;C:C;G:A;C:A;G:B;C:B;G:C;C:C;G:A;C:A;G:B;C:B;G:C;C:C;');
    end;

    [Test]
    procedure FindFirst_OutsideView_LastRow_Stmt()
    begin
        Cell('D', 'HIDE', 'First', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|C|c|G:A;C:A;G:B;C:B;G:C;C:C;G:A;C:A;G:B;C:B;G:C;C:C;G:A;C:A;G:B;C:B;G:C;C:C;');
    end;

    [Test]
    procedure FindNext_OutsideView_Used()
    begin
        Cell('B', 'HIDE', 'Next', 'z', true, 'No|D|d|G:C;C:C;G:D;C:D;G:A;C:A;G:C;C:C;G:D;C:D;G:A;C:A;G:C;C:C;G:D;C:D;');
    end;

    [Test]
    procedure FindNext_OutsideView_Stmt()
    begin
        Cell('B', 'HIDE', 'Next', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|G:C;C:C;G:D;C:D;G:A;C:A;G:C;C:C;G:D;C:D;G:A;C:A;G:C;C:C;G:D;C:D;');
    end;

    [Test]
    procedure FindNext_OutsideView_FirstRow_Used()
    begin
        Cell('A', 'HIDE', 'Next', 'z', true, 'No|D|d|G:B;C:B;G:C;C:C;G:D;C:D;G:B;C:B;G:C;C:C;G:D;C:D;G:B;C:B;G:C;C:C;G:D;C:D;');
    end;

    [Test]
    procedure FindNext_OutsideView_FirstRow_Stmt()
    begin
        Cell('A', 'HIDE', 'Next', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|D|d|G:B;C:B;G:C;C:C;G:D;C:D;G:B;C:B;G:C;C:C;G:D;C:D;G:B;C:B;G:C;C:C;G:D;C:D;');
    end;

    [Test]
    procedure FindNext_OutsideView_LastRow_Used()
    begin
        Cell('D', 'HIDE', 'Next', 'z', true, 'No|D|d|G:A;C:A;G:B;C:B;G:C;C:C;G:A;C:A;G:B;C:B;G:C;C:C;');
    end;

    [Test]
    procedure FindNext_OutsideView_LastRow_Stmt()
    begin
        Cell('D', 'HIDE', 'Next', 'z', false, 'noerr/Dialog|D|d|G:A;C:A;G:B;C:B;G:C;C:C;G:A;C:A;G:B;C:B;G:C;C:C;');
    end;

    [Test]
    procedure FindPrevious_OutsideView_Used()
    begin
        Cell('B', 'HIDE', 'Prev', 'z', true, 'No|A|a|G:A;C:A;G:A;C:A;G:C;C:C;G:D;C:D;G:A;C:A;');
    end;

    [Test]
    procedure FindPrevious_OutsideView_Stmt()
    begin
        Cell('B', 'HIDE', 'Prev', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|A|a|G:A;C:A;G:A;C:A;G:C;C:C;G:D;C:D;G:A;C:A;');
    end;

    [Test]
    procedure FindPrevious_OutsideView_FirstRow_Used()
    begin
        Cell('A', 'HIDE', 'Prev', 'z', true, 'No|A|a|G:B;C:B;G:C;C:C;G:D;C:D;G:B;C:B;G:C;C:C;G:D;C:D;');
    end;

    [Test]
    procedure FindPrevious_OutsideView_FirstRow_Stmt()
    begin
        Cell('A', 'HIDE', 'Prev', 'z', false, 'noerr/Dialog|A|a|G:B;C:B;G:C;C:C;G:D;C:D;G:B;C:B;G:C;C:C;G:D;C:D;');
    end;

    [Test]
    procedure FindPrevious_OutsideView_LastRow_Used()
    begin
        Cell('D', 'HIDE', 'Prev', 'z', true, 'No|A|a|G:C;C:C;G:B;C:B;G:A;C:A;G:A;C:A;G:B;C:B;G:C;C:C;G:A;C:A;');
    end;

    [Test]
    procedure FindPrevious_OutsideView_LastRow_Stmt()
    begin
        Cell('D', 'HIDE', 'Prev', 'z', false, 'The row does not exist on the TestPage./TestRowNotFound|A|a|G:C;C:C;G:B;C:B;G:A;C:A;G:A;C:A;G:B;C:B;G:C;C:C;G:A;C:A;');
    end;

    [Test]
    procedure GoToKey_OutsideView_Used()
    begin
        Cell('B', 'HIDE', 'Key', 'ZZ', true, 'No|B|b|G:A;C:A;G:C;C:C;G:D;C:D;G:A;C:A;G:C;C:C;G:D;C:D;');
    end;

    [Test]
    procedure GoToKey_OutsideView_Stmt()
    begin
        Cell('B', 'HIDE', 'Key', 'ZZ', false, 'refused');
    end;

    [Test]
    procedure GoToRecord_OutsideView_Used()
    begin
        Cell('B', 'HIDE', 'Rec', 'ZZ', true, 'No|B|b|G:A;C:A;G:C;C:C;G:D;C:D;G:A;C:A;G:C;C:C;G:D;C:D;');
    end;

    [Test]
    procedure GoToRecord_OutsideView_Stmt()
    begin
        Cell('B', 'HIDE', 'Rec', 'ZZ', false, 'refused');
    end;

    [Test]
    procedure GoToKey_Lowercase_OutsideView_Used()
    begin
        Cell('B', 'HIDE', 'Low', 'zz', true, 'No|B|b|');
    end;

    [Test]
    procedure GoToKey_Lowercase_OutsideView_Stmt()
    begin
        Cell('B', 'HIDE', 'Low', 'zz', false, 'refused');
    end;

    [Test]
    procedure GoToKey_Integer_OutsideView_Used()
    begin
        Cell('B', 'HIDE', 'Int', '', true, 'No|B|b|');
    end;

    [Test]
    procedure GoToKey_Integer_OutsideView_Stmt()
    begin
        Cell('B', 'HIDE', 'Int', '', false, 'refused');
    end;
}
