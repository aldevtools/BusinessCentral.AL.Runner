// TestPage.Close() in the handler of a statement Page.RunModal(Id, Rec) over an empty view, on a page or record fact 1882
// did not measure: main's refusal stays.
page 79680 "NR ELK3 NoIns List"
{
    PageType = List;
    SourceTable = "NR ELK2 Hdr";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;
    InsertAllowed = false;
    DeleteAllowed = false;
    layout { area(Content) { repeater(Rows) { field("No."; Rec."No.") { ApplicationArea = All; } } } }
}

page 79681 "NR ELK3 Find List"
{
    PageType = List;
    SourceTable = "NR ELK2 Hdr";
    ApplicationArea = All;
    UsageCategory = None;
    Editable = false;
    layout { area(Content) { repeater(Rows) { field("No."; Rec."No.") { ApplicationArea = All; } } } }
    trigger OnFindRecord(Which: Text): Boolean
    begin
        exit(Rec.Find(Which));
    end;

    trigger OnClosePage()
    begin
        Rec."No." := 'CLOSED';
    end;
}

codeunit 79681 "NR ELK3 Close Tests"
{
    Subtype = Test;

    local procedure Show(var R: Record "NR ELK2 Hdr"): Text
    begin
        exit(StrSubstNo('%1/%2/%3/%4/%5|%6', R."Doc Type", R."No.", R."Group Code", R.Descr, R.Note, R.GetFilters()));
    end;

    local procedure StatementTpClose(PageId: Integer; Shape: Text): Text
    var
        Hdr: Record "NR ELK2 Hdr";
    begin
        Hdr.DeleteAll();
        ClearLastError();
        case Shape of
            'FG8':
                begin
                    Hdr.FilterGroup(8);
                    Hdr.SetFilter("No.", 'ORD-X');
                    Hdr.FilterGroup(0);
                end;
            'Marked':
                begin
                    Hdr.SetFilter("No.", 'ORD-X');
                    Hdr.MarkedOnly(true);
                end;
            else
                Hdr.SetFilter("No.", 'ORD-X');
        end;
        asserterror Page.RunModal(PageId, Hdr);
        exit(Show(Hdr) + '|' + GetLastErrorCode() + '|' + GetLastErrorText());
    end;

    [Test]
    [HandlerFunctions('NoInsClose')]
    procedure Statement_NoInsList_TpClose()
    begin
        Error('%1', StatementTpClose(Page::"NR ELK3 NoIns List", ''));
    end;

    [Test]
    [HandlerFunctions('FindClose')]
    procedure Statement_FindList_TpClose()
    begin
        Error('%1', StatementTpClose(Page::"NR ELK3 Find List", ''));
    end;

    [Test]
    [HandlerFunctions('ListClose')]
    procedure Statement_FilterGroup8_TpClose()
    begin
        Error('%1', StatementTpClose(Page::"NR ELK2 List", 'FG8'));
    end;

    [Test]
    [HandlerFunctions('ListClose')]
    procedure Statement_MarkedOnly_TpClose()
    begin
        Error('%1', StatementTpClose(Page::"NR ELK2 List", 'Marked'));
    end;

    [ModalPageHandler]
    procedure NoInsClose(var P: TestPage "NR ELK3 NoIns List")
    begin
        P.Close();
    end;

    [ModalPageHandler]
    procedure FindClose(var P: TestPage "NR ELK3 Find List")
    begin
        P.Close();
    end;

    [ModalPageHandler]
    procedure ListClose(var P: TestPage "NR ELK2 List")
    begin
        P.Close();
    end;
}
