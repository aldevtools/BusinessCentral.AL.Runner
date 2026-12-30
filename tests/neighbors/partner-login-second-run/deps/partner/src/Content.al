// Holders whose record global another app's company open changes without changing the number of its filters or marks:
// the filter value, the current key, the sort order, which row is marked. Each is filled by its own app's login.
table 60902 "PL Keyed"
{
    fields
    {
        field(1; No; Code[20]) { }
        field(2; Name; Text[30]) { }
    }
    keys
    {
        key(PK; No) { }
        key(ByName; Name) { }
    }
}

codeunit 60932 "PL By Filter"
{
    SingleInstance = true;

    var
        R: Record "PL Keyed";

    procedure Fill()
    begin
        R.SetRange(No, 'A');
    end;

    procedure Change()
    begin
        R.SetRange(No, 'B');
    end;

    procedure Get(): Text
    begin
        exit(R.GetFilter(No));
    end;
}

codeunit 60933 "PL By Key"
{
    SingleInstance = true;

    var
        R: Record "PL Keyed";

    procedure Fill()
    begin
        R.SetRange(No, 'A');
    end;

    procedure Change()
    begin
        R.SetCurrentKey(Name);
    end;

    procedure Get(): Text
    begin
        exit(R.CurrentKey());
    end;
}

codeunit 60934 "PL By Order"
{
    SingleInstance = true;

    var
        R: Record "PL Keyed";

    procedure Fill()
    begin
        R.SetRange(No, 'A');
    end;

    procedure Change()
    begin
        R.Ascending(false);
    end;

    procedure Get(): Text
    begin
        exit(Format(R.Ascending()));
    end;
}

codeunit 60935 "PL By Mark"
{
    SingleInstance = true;

    var
        R: Record "PL Keyed";

    procedure Fill()
    begin
        Add('A');
        Add('B');
        R.Get('A');
        R.Mark(true);
    end;

    local procedure Add(Which: Code[20])
    begin
        R.No := Which;
        if R.Insert() then;
    end;

    procedure Change()
    begin
        R.Get('A');
        R.Mark(false);
        R.Get('B');
        R.Mark(true);
        // The buffer as it was, so only the marks differ.
        R.Get('A');
    end;

    procedure Get(): Text
    begin
        R.MarkedOnly(true);
        if R.FindFirst() then
            exit(R.No);
        exit('none');
    end;
}

codeunit 60936 "PL By Array"
{
    SingleInstance = true;

    var
        R: array[2] of Record "PL Keyed";

    procedure Fill()
    begin
        R[2].SetRange(No, 'A');
    end;

    procedure Change()
    begin
        R[2].SetRange(No, 'B');
    end;

    procedure Get(): Text
    begin
        exit(R[2].GetFilter(No));
    end;
}

codeunit 60937 "PL Member"
{
    var
        R: Record "PL Keyed";

    procedure Filter(Which: Code[20])
    begin
        R.SetRange(No, Which);
    end;

    procedure Get(): Text
    begin
        exit(R.GetFilter(No));
    end;
}

codeunit 60938 "PL By Member"
{
    SingleInstance = true;

    var
        Member: Codeunit "PL Member";

    procedure Fill()
    begin
        Member.Filter('A');
    end;

    procedure Change()
    begin
        Member.Filter('B');
    end;

    procedure Get(): Text
    begin
        exit(Member.Get());
    end;
}

// Its record global is only read by the other app: nothing the holder holds changes.
codeunit 60939 "PL Only Read"
{
    SingleInstance = true;

    var
        R: Record "PL Keyed";

    procedure Fill()
    begin
        R.SetRange(No, 'A');
    end;

    procedure Get(): Text
    begin
        exit(R.GetFilter(No));
    end;
}

codeunit 60941 "PL Content Login"
{
    [EventSubscriber(ObjectType::Codeunit, Codeunit::"System Initialization", 'OnAfterLogin', '', false, false)]
    local procedure Login()
    var
        ByFilter: Codeunit "PL By Filter";
        ByKey: Codeunit "PL By Key";
        ByOrder: Codeunit "PL By Order";
        ByMark: Codeunit "PL By Mark";
        ByArray: Codeunit "PL By Array";
        ByMember: Codeunit "PL By Member";
        OnlyRead: Codeunit "PL Only Read";
    begin
        ByFilter.Fill();
        ByKey.Fill();
        ByOrder.Fill();
        ByMark.Fill();
        ByArray.Fill();
        ByMember.Fill();
        OnlyRead.Fill();
    end;
}
