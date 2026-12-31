table 77430 "HFN Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; "No."; Code[20]) { }
        field(2; Batch; Integer) { }
    }
    keys
    {
        key(PK; "No.") { Clustered = true; }
    }
}

codeunit 77430 "HFN Log"
{
    SingleInstance = true;

    var
        Entries: Text;
        Mode: Text;
        KCount: Integer;

    procedure Start(Rows: Integer; NewMode: Text)
    var
        R: Record "HFN Row";
    begin
        R.DeleteAll();
        Fill(R, Rows);
        KCount := Rows;
        Mode := NewMode;
        Entries := '';
    end;

    procedure Fill(var R: Record "HFN Row"; Rows: Integer)
    var
        I: Integer;
    begin
        for I := 1 to Rows do
            AddRow(R, 'K', I, 1);
        for I := 1 to 3 do begin
            AddRow(R, 'A', I, 4);
            AddRow(R, 'B', I, 5);
            AddRow(R, 'P', I, 3);
            AddRow(R, 'Q', I, 5);
        end;
    end;

    local procedure AddRow(var R: Record "HFN Row"; First: Text; Number: Integer; Batch: Integer)
    begin
        R.Init();
        R."No." := Code3(First, Number);
        R.Batch := Batch;
        R.Insert();
    end;

    procedure Code3(First: Text; Number: Integer): Code[20]
    begin
        exit(CopyStr(First + Format(Number, 0, '<Integer,3><Filler Character,0>'), 1, 20));
    end;

    procedure Rows(): Integer
    begin
        exit(KCount);
    end;

    procedure GetMode(): Text
    begin
        exit(Mode);
    end;

    // 1 = the opening view, 2 = keeps the K rows, 3 = rows after, 4 = rows before, 5 = both, 7 = range, 9 = none.
    procedure Apply(var R: Record "HFN Row"; Sel: Integer)
    begin
        // 'two': a fixed filter in group 0 and the header's in group 2, both on Batch.
        case Mode of
            'g1':
                R.FilterGroup(1);
            'g2':
                R.FilterGroup(2);
            'two':
                begin
                    R.SetFilter(Batch, '1|5');
                    R.FilterGroup(2);
                end;
        end;
        ApplyIn(R, Sel);
        R.FilterGroup(0);
    end;

    local procedure ApplyIn(var R: Record "HFN Row"; Sel: Integer)
    begin
        if Mode = 'key' then begin
            if Sel = 1 then
                R.SetFilter("No.", 'K001|K002')
            else
                R.SetRange("No.", 'P001');
            exit;
        end;
        case Sel of
            2:
                R.SetFilter(Batch, '1|4');
            7:
                R.SetRange(Batch, 3, 4);
            8:
                R.SetRange(Batch, 0, 1);
            else
                R.SetRange(Batch, Sel);
        end;
    end;

    procedure Add(Entry: Text)
    begin
        Entries += Entry + ';';
    end;

    procedure Take(): Text
    begin
        exit(Entries);
    end;
}
