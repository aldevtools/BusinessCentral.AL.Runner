codeunit 95001 "RST Log"
{
    SingleInstance = true;

    var
        Text: TextBuilder;
        Calls: Integer;
        Plan: Text;
        Arm: Text;
        IsGetter: Boolean;
        IsQuiet: Boolean;
        IsArmed: Boolean;

    procedure Add(Entry: Text)
    begin
        if not IsQuiet then
            Text.Append(Entry);
    end;

    procedure Take() Result: Text
    begin
        Result := Text.ToText();
        Text.Clear();
    end;

    procedure NextCall(): Integer
    begin
        Calls += 1;
        exit(Calls);
    end;

    procedure Set(NewPlan: Text; NewArm: Text; NewGetter: Boolean)
    begin
        Text.Clear();
        Calls := 0;
        Plan := NewPlan;
        Arm := NewArm;
        IsGetter := NewGetter;
        IsQuiet := false;
        IsArmed := false;
    end;

    procedure GetPlan(): Text
    begin
        exit(Plan);
    end;

    procedure LastStep(Who: Text)
    begin
        if Arm = Who then
            IsArmed := true;
    end;

    procedure Armed(): Boolean
    begin
        exit(IsArmed);
    end;

    procedure Getter(): Boolean
    begin
        exit(IsGetter);
    end;

    procedure SetQuiet()
    begin
        IsQuiet := true;
    end;

    procedure Quiet(): Boolean
    begin
        exit(IsQuiet);
    end;

    procedure Flag(Value: Boolean)
    begin
        if Value then
            Add('+')
        else
            Add('-');
    end;

    procedure Ended()
    begin
        case GetLastErrorText() of
            'end':
                Add('.');
            'The object has been run. Use the function CLEAR(Report).':
                Add('!R');
            'A transaction must be started before changes can be made to the database.':
                Add('!B');
            else
                Add('!' + CopyStr(GetLastErrorText(), 1, 60));
        end;
    end;
}

table 95002 "RST Row"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

table 95003 "RST Target"
{
    DataClassification = SystemMetadata;

    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
    }
    keys { key(PK; Id) { Clustered = true; } }
}

report 95010 "RST Page"
{
    UsageCategory = None;
    

    dataset
    {
        dataitem(Row; "RST Row")
        {
            column(Id_Row; Id) { }
        }
    }

    requestpage
    {
        trigger OnInit()
        begin
            Log.Add('p');
        end;

        trigger OnOpenPage()
        begin
            Log.Add('O');
        end;
    }

    trigger OnInitReport()
    begin
        Log.Add('i');
    end;

    trigger OnPreReport()
    begin
        Log.Add('r');
    end;

    var
        Log: Codeunit "RST Log";
}

report 95011 "RST Proc"
{
    UsageCategory = None;
    ProcessingOnly = true;

    dataset
    {
        dataitem(Row; "RST Row")
        {
            column(Id_Row; Id) { }
        }
    }

    requestpage
    {
        trigger OnInit()
        begin
            Log.Add('p');
        end;

        trigger OnOpenPage()
        begin
            Log.Add('O');
        end;
    }

    trigger OnInitReport()
    begin
        Log.Add('i');
    end;

    trigger OnPreReport()
    begin
        Log.Add('r');
    end;

    var
        Log: Codeunit "RST Log";
}

report 95012 "RST Off"
{
    UsageCategory = None;
    UseRequestPage = false;

    dataset
    {
        dataitem(Row; "RST Row")
        {
            column(Id_Row; Id) { }
        }
    }

    requestpage
    {
        trigger OnInit()
        begin
            Log.Add('p');
        end;

        trigger OnOpenPage()
        begin
            Log.Add('O');
        end;
    }

    trigger OnInitReport()
    begin
        Log.Add('i');
    end;

    trigger OnPreReport()
    begin
        Log.Add('r');
    end;

    var
        Log: Codeunit "RST Log";
}

report 95013 "RST Bare"
{
    UsageCategory = None;
    

    dataset
    {
        dataitem(Row; "RST Row")
        {
            column(Id_Row; Id) { }
        }
    }

    trigger OnInitReport()
    begin
        Log.Add('i');
    end;

    trigger OnPreReport()
    begin
        Log.Add('r');
    end;

    var
        Log: Codeunit "RST Log";
}

codeunit 95020 "RST Page Tests"
{
    Subtype = Test;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Test_1()
    begin
        Cell('o', '', 'T', false, 'ipH!B');
        Cell('o', '', '', true, 'ipH+oip+.');
        Cell('U', '', 'T', false, 'ipH!B');
        Cell('U', '', '', true, 'ipH+U+.');
        Cell('X', '', 'T', false, 'ipHwX.');
        Cell('X', '', '', true, 'ipH-X-.');
        Cell('W', '', 'T', false, 'ipHwW.');
        Cell('W', '', '', true, 'ipH-W-.');
        Cell('S', '', 'T', false, 'iprS.');
        Cell('S', '', '', true, 'iprS+.');
        Cell('s', '', 'T', false, 'ipr+s.');
        Cell('s', '', '', true, 'ipr+s+.');
        Cell('q', '', 'T', false, 'ipH!B');
        Cell('q', '', '', true, 'ipH+q+.');
        Cell('1o', '', 'T', false, 'ip1H!B');
        Cell('1o', '', '', true, 'ip1+H+oip+.');
        Cell('1U', '', 'T', false, 'ip1H!B');
        Cell('1U', '', '', true, 'ip1+H+U+.');
        Cell('1X', '', 'T', false, 'ip1HwX.');
        Cell('1X', '', '', true, 'ip1+H-X-.');
        Cell('1W', '', 'T', false, 'ip1HwW.');
        Cell('1W', '', '', true, 'ip1+H-W-.');
        Cell('1S', '', 'T', false, 'ip1rS.');
        Cell('1S', '', '', true, 'ip1+rS+.');
        Cell('1s', '', 'T', false, 'ip1r+s.');
        Cell('1s', '', '', true, 'ip1+r+s+.');
        Cell('1q', '', 'T', false, 'ip1H!B');
        Cell('1q', '', '', true, 'ip1+H+q+.');
        Cell('0o', '', 'T', false, 'ip0Hwo.');
        Cell('0o', '', '', true, 'ip0-H-oip+.');
        Cell('0U', '', 'T', false, 'ip0HwU.');
        Cell('0U', '', '', true, 'ip0-H-U-.');
        Cell('0X', '', 'T', false, 'ip0HwX.');
        Cell('0X', '', '', true, 'ip0-H-X-.');
        Cell('0W', '', 'T', false, 'ip0HwW.');
        Cell('0W', '', '', true, 'ip0-H-W-.');
        Cell('0S', '', 'T', false, 'ip0rS.');
        Cell('0S', '', '', true, 'ip0-rS-.');
        Cell('0s', '', 'T', false, 'ip0r+s.');
        Cell('0s', '', '', true, 'ip0-r+s-.');
        Cell('0q', '', 'T', false, 'ip0H!B');
        Cell('0q', '', '', true, 'ip0-H+q+.');
        Cell('Xo', '', 'T', false, 'ipHXHwo.');
        Cell('Xo', '', '', true, 'ipH-X-H-oip+.');
        Cell('XU', '', 'T', false, 'ipHXHwU.');
        Cell('XU', '', '', true, 'ipH-X-H-U-.');
        Cell('XX', '', 'T', false, 'ipHXHwX.');
        Cell('XX', '', '', true, 'ipH-X-H-X-.');
        Cell('XW', '', 'T', false, 'ipHXHwW.');
        Cell('XW', '', '', true, 'ipH-X-H-W-.');
        Cell('XS', '', 'T', false, 'ipHXrS.');
        Cell('XS', '', '', true, 'ipH-X-rS-.');
        Cell('Xs', '', 'T', false, 'ipHXr+s.');
        Cell('Xs', '', '', true, 'ipH-X-r+s-.');
        Cell('Xq', '', 'T', false, 'ipHXH!B');
        Cell('Xq', '', '', true, 'ipH-X-H+q+.');
        Cell('Wo', '', 'T', false, 'ipHWHwo.');
        Cell('Wo', '', '', true, 'ipH-W-H-oip+.');
        Cell('WU', '', 'T', false, 'ipHWHwU.');
        Cell('WU', '', '', true, 'ipH-W-H-U-.');
        Cell('WX', '', 'T', false, 'ipHWHwX.');
        Cell('WX', '', '', true, 'ipH-W-H-X-.');
        Cell('WW', '', 'T', false, 'ipHWHwW.');
        Cell('WW', '', '', true, 'ipH-W-H-W-.');
        Cell('WS', '', 'T', false, 'ipHWrS.');
        Cell('WS', '', '', true, 'ipH-W-rS-.');
        Cell('Ws', '', 'T', false, 'ipHWr+s.');
        Cell('Ws', '', '', true, 'ipH-W-r+s-.');
        Cell('Wq', '', 'T', false, 'ipHWH!B');
        Cell('Wq', '', '', true, 'ipH-W-H+q+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Test_2()
    begin
        Cell('So', '', 'T', false, 'iprSH!B');
        Cell('So', '', '', true, 'iprS+H+oip+.');
        Cell('SU', '', 'T', false, 'iprSH!B');
        Cell('SU', '', '', true, 'iprS+H+U+.');
        Cell('SX', '', 'T', false, 'iprSHwX.');
        Cell('SX', '', '', true, 'iprS+H-X-.');
        Cell('SW', '', 'T', false, 'iprSHwW.');
        Cell('SW', '', '', true, 'iprS+H-W-.');
        Cell('SS', '', 'T', false, 'iprS!R');
        Cell('SS', '', '', true, 'iprS+!R+');
        Cell('Ss', '', 'T', false, 'iprS-s.');
        Cell('Ss', '', '', true, 'iprS+-s+.');
        Cell('Sq', '', 'T', false, 'iprSH!B');
        Cell('Sq', '', '', true, 'iprS+H+q+.');
        Cell('qo', '', 'T', false, 'ipHqH!B');
        Cell('qo', '', '', true, 'ipH+q+H+oip+.');
        Cell('qU', '', 'T', false, 'ipHqH!B');
        Cell('qU', '', '', true, 'ipH+q+H+U+.');
        Cell('qX', '', 'T', false, 'ipHqHwX.');
        Cell('qX', '', '', true, 'ipH+q+H-X-.');
        Cell('qW', '', 'T', false, 'ipHqHwW.');
        Cell('qW', '', '', true, 'ipH+q+H-W-.');
        Cell('qS', '', 'T', false, 'ipHqrS.');
        Cell('qS', '', '', true, 'ipH+q+rS+.');
        Cell('qs', '', 'T', false, 'ipHqr+s.');
        Cell('qs', '', '', true, 'ipH+q+r+s+.');
        Cell('qq', '', 'T', false, 'ipHqH!B');
        Cell('qq', '', '', true, 'ipH+q+H+q+.');
        Cell('oo', '', 'T', false, 'ipHoipH!B');
        Cell('oo', '', '', true, 'ipH+oip+H+oip+.');
        Cell('oU', '', 'T', false, 'ipHoipH!B');
        Cell('oU', '', '', true, 'ipH+oip+H+U+.');
        Cell('oX', '', 'T', false, 'ipHoipHwX.');
        Cell('oX', '', '', true, 'ipH+oip+H-X-.');
        Cell('oW', '', 'T', false, 'ipHoipHwW.');
        Cell('oW', '', '', true, 'ipH+oip+H-W-.');
        Cell('oS', '', 'T', false, 'ipHoiprS.');
        Cell('oS', '', '', true, 'ipH+oip+rS+.');
        Cell('os', '', 'T', false, 'ipHoipr+s.');
        Cell('os', '', '', true, 'ipH+oip+r+s+.');
        Cell('oq', '', 'T', false, 'ipHoipH!B');
        Cell('oq', '', '', true, 'ipH+oip+H+q+.');
        Cell('Uo', '', 'T', false, 'ipHUH!B');
        Cell('Uo', '', '', true, 'ipH+U+H+oip+.');
        Cell('UU', '', 'T', false, 'ipHUH!B');
        Cell('UU', '', '', true, 'ipH+U+H+U+.');
        Cell('UX', '', 'T', false, 'ipHUHwX.');
        Cell('UX', '', '', true, 'ipH+U+H-X-.');
        Cell('UW', '', 'T', false, 'ipHUHwW.');
        Cell('UW', '', '', true, 'ipH+U+H-W-.');
        Cell('US', '', 'T', false, 'ipHUrS.');
        Cell('US', '', '', true, 'ipH+U+rS+.');
        Cell('Us', '', 'T', false, 'ipHUr+s.');
        Cell('Us', '', '', true, 'ipH+U+r+s+.');
        Cell('Uq', '', 'T', false, 'ipHUH!B');
        Cell('Uq', '', '', true, 'ipH+U+H+q+.');
        Cell('Co', '', 'T', false, 'CipH!B');
        Cell('Co', '', '', true, 'Cip+H+oip+.');
        Cell('CU', '', 'T', false, 'CipH!B');
        Cell('CU', '', '', true, 'Cip+H+U+.');
        Cell('CX', '', 'T', false, 'CipHwX.');
        Cell('CX', '', '', true, 'Cip+H-X-.');
        Cell('CW', '', 'T', false, 'CipHwW.');
        Cell('CW', '', '', true, 'Cip+H-W-.');
        Cell('CS', '', 'T', false, 'CiprS.');
        Cell('CS', '', '', true, 'Cip+rS+.');
        Cell('Cs', '', 'T', false, 'Cipr+s.');
        Cell('Cs', '', '', true, 'Cip+r+s+.');
        Cell('Cq', '', 'T', false, 'CipH!B');
        Cell('Cq', '', '', true, 'Cip+H+q+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Handed_n_1()
    begin
        Cell('n', 'o', 'H', false, 'ipHH!B');
        Cell('n', 'o', '', true, 'ipH+H+oip+nip+.');
        Cell('n', 'U', 'H', false, 'ipHH!B');
        Cell('n', 'U', '', true, 'ipH+H+U+nip+.');
        Cell('n', 'X', 'H', false, 'ipHH!B');
        Cell('n', 'X', '', true, 'ipH+H-X-nip+.');
        Cell('n', 'W', 'H', false, 'ipHH!B');
        Cell('n', 'W', '', true, 'ipH+H-W-nip+.');
        Cell('n', 'S', 'H', false, 'ipHrSn.');
        Cell('n', 'S', '', true, 'ipH+rS+nip+.');
        Cell('n', 's', 'H', false, 'ipHr+sn.');
        Cell('n', 's', '', true, 'ipH+r+s+nip+.');
        Cell('n', 'q', 'H', false, 'ipHH!B');
        Cell('n', 'q', '', true, 'ipH+H+q+nip+.');
        Cell('n', '1o', 'H', false, 'ipH1H!B');
        Cell('n', '1o', '', true, 'ipH+1+H+oip+nip+.');
        Cell('n', '1U', 'H', false, 'ipH1H!B');
        Cell('n', '1U', '', true, 'ipH+1+H+U+nip+.');
        Cell('n', '1X', 'H', false, 'ipH1H!B');
        Cell('n', '1X', '', true, 'ipH+1+H-X-nip+.');
        Cell('n', '1W', 'H', false, 'ipH1H!B');
        Cell('n', '1W', '', true, 'ipH+1+H-W-nip+.');
        Cell('n', '1S', 'H', false, 'ipH1rSn.');
        Cell('n', '1S', '', true, 'ipH+1+rS+nip+.');
        Cell('n', '1s', 'H', false, 'ipH1r+sn.');
        Cell('n', '1s', '', true, 'ipH+1+r+s+nip+.');
        Cell('n', '1q', 'H', false, 'ipH1H!B');
        Cell('n', '1q', '', true, 'ipH+1+H+q+nip+.');
        Cell('n', '0o', 'H', false, 'ipH0H!B');
        Cell('n', '0o', '', true, 'ipH+0-H-oip+nip+.');
        Cell('n', '0U', 'H', false, 'ipH0H!B');
        Cell('n', '0U', '', true, 'ipH+0-H-U-nip+.');
        Cell('n', '0X', 'H', false, 'ipH0H!B');
        Cell('n', '0X', '', true, 'ipH+0-H-X-nip+.');
        Cell('n', '0W', 'H', false, 'ipH0H!B');
        Cell('n', '0W', '', true, 'ipH+0-H-W-nip+.');
        Cell('n', '0S', 'H', false, 'ipH0rSn.');
        Cell('n', '0S', '', true, 'ipH+0-rS-nip+.');
        Cell('n', '0s', 'H', false, 'ipH0r+sn.');
        Cell('n', '0s', '', true, 'ipH+0-r+s-nip+.');
        Cell('n', '0q', 'H', false, 'ipH0H!B');
        Cell('n', '0q', '', true, 'ipH+0-H+q+nip+.');
        Cell('n', 'Xo', 'H', false, 'ipHHXH!B');
        Cell('n', 'Xo', '', true, 'ipH+H-X-H-oip+nip+.');
        Cell('n', 'XU', 'H', false, 'ipHHXH!B');
        Cell('n', 'XU', '', true, 'ipH+H-X-H-U-nip+.');
        Cell('n', 'XX', 'H', false, 'ipHHXH!B');
        Cell('n', 'XX', '', true, 'ipH+H-X-H-X-nip+.');
        Cell('n', 'XW', 'H', false, 'ipHHXH!B');
        Cell('n', 'XW', '', true, 'ipH+H-X-H-W-nip+.');
        Cell('n', 'XS', 'H', false, 'ipHHXrSn.');
        Cell('n', 'XS', '', true, 'ipH+H-X-rS-nip+.');
        Cell('n', 'Xs', 'H', false, 'ipHHXr+sn.');
        Cell('n', 'Xs', '', true, 'ipH+H-X-r+s-nip+.');
        Cell('n', 'Xq', 'H', false, 'ipHHXH!B');
        Cell('n', 'Xq', '', true, 'ipH+H-X-H+q+nip+.');
        Cell('n', 'Wo', 'H', false, 'ipHHWH!B');
        Cell('n', 'Wo', '', true, 'ipH+H-W-H-oip+nip+.');
        Cell('n', 'WU', 'H', false, 'ipHHWH!B');
        Cell('n', 'WU', '', true, 'ipH+H-W-H-U-nip+.');
        Cell('n', 'WX', 'H', false, 'ipHHWH!B');
        Cell('n', 'WX', '', true, 'ipH+H-W-H-X-nip+.');
        Cell('n', 'WW', 'H', false, 'ipHHWH!B');
        Cell('n', 'WW', '', true, 'ipH+H-W-H-W-nip+.');
        Cell('n', 'WS', 'H', false, 'ipHHWrSn.');
        Cell('n', 'WS', '', true, 'ipH+H-W-rS-nip+.');
        Cell('n', 'Ws', 'H', false, 'ipHHWr+sn.');
        Cell('n', 'Ws', '', true, 'ipH+H-W-r+s-nip+.');
        Cell('n', 'Wq', 'H', false, 'ipHHWH!B');
        Cell('n', 'Wq', '', true, 'ipH+H-W-H+q+nip+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Handed_n_2()
    begin
        Cell('n', 'So', 'H', false, 'ipHrSH!B');
        Cell('n', 'So', '', true, 'ipH+rS+H+oip+nip+.');
        Cell('n', 'SU', 'H', false, 'ipHrSH!B');
        Cell('n', 'SU', '', true, 'ipH+rS+H+U+nip+.');
        Cell('n', 'SX', 'H', false, 'ipHrSH!B');
        Cell('n', 'SX', '', true, 'ipH+rS+H-X-nip+.');
        Cell('n', 'SW', 'H', false, 'ipHrSH!B');
        Cell('n', 'SW', '', true, 'ipH+rS+H-W-nip+.');
        Cell('n', 'SS', 'H', false, 'ipHrS!R');
        Cell('n', 'SS', '', true, 'ipH+rS+!Rip+');
        Cell('n', 'Ss', 'H', false, 'ipHrS-sn.');
        Cell('n', 'Ss', '', true, 'ipH+rS+-s+nip+.');
        Cell('n', 'Sq', 'H', false, 'ipHrSH!B');
        Cell('n', 'Sq', '', true, 'ipH+rS+H+q+nip+.');
        Cell('n', 'qo', 'H', false, 'ipHHqH!B');
        Cell('n', 'qo', '', true, 'ipH+H+q+H+oip+nip+.');
        Cell('n', 'qU', 'H', false, 'ipHHqH!B');
        Cell('n', 'qU', '', true, 'ipH+H+q+H+U+nip+.');
        Cell('n', 'qX', 'H', false, 'ipHHqH!B');
        Cell('n', 'qX', '', true, 'ipH+H+q+H-X-nip+.');
        Cell('n', 'qW', 'H', false, 'ipHHqH!B');
        Cell('n', 'qW', '', true, 'ipH+H+q+H-W-nip+.');
        Cell('n', 'qS', 'H', false, 'ipHHqrSn.');
        Cell('n', 'qS', '', true, 'ipH+H+q+rS+nip+.');
        Cell('n', 'qs', 'H', false, 'ipHHqr+sn.');
        Cell('n', 'qs', '', true, 'ipH+H+q+r+s+nip+.');
        Cell('n', 'qq', 'H', false, 'ipHHqH!B');
        Cell('n', 'qq', '', true, 'ipH+H+q+H+q+nip+.');
        Cell('n', 'oo', 'H', false, 'ipHHoipH!B');
        Cell('n', 'oo', '', true, 'ipH+H+oip+H+oip+nip+.');
        Cell('n', 'oU', 'H', false, 'ipHHoipH!B');
        Cell('n', 'oU', '', true, 'ipH+H+oip+H+U+nip+.');
        Cell('n', 'oX', 'H', false, 'ipHHoipH!B');
        Cell('n', 'oX', '', true, 'ipH+H+oip+H-X-nip+.');
        Cell('n', 'oW', 'H', false, 'ipHHoipH!B');
        Cell('n', 'oW', '', true, 'ipH+H+oip+H-W-nip+.');
        Cell('n', 'oS', 'H', false, 'ipHHoiprSn.');
        Cell('n', 'oS', '', true, 'ipH+H+oip+rS+nip+.');
        Cell('n', 'os', 'H', false, 'ipHHoipr+sn.');
        Cell('n', 'os', '', true, 'ipH+H+oip+r+s+nip+.');
        Cell('n', 'oq', 'H', false, 'ipHHoipH!B');
        Cell('n', 'oq', '', true, 'ipH+H+oip+H+q+nip+.');
        Cell('n', 'Uo', 'H', false, 'ipHHUH!B');
        Cell('n', 'Uo', '', true, 'ipH+H+U+H+oip+nip+.');
        Cell('n', 'UU', 'H', false, 'ipHHUH!B');
        Cell('n', 'UU', '', true, 'ipH+H+U+H+U+nip+.');
        Cell('n', 'UX', 'H', false, 'ipHHUH!B');
        Cell('n', 'UX', '', true, 'ipH+H+U+H-X-nip+.');
        Cell('n', 'UW', 'H', false, 'ipHHUH!B');
        Cell('n', 'UW', '', true, 'ipH+H+U+H-W-nip+.');
        Cell('n', 'US', 'H', false, 'ipHHUrSn.');
        Cell('n', 'US', '', true, 'ipH+H+U+rS+nip+.');
        Cell('n', 'Us', 'H', false, 'ipHHUr+sn.');
        Cell('n', 'Us', '', true, 'ipH+H+U+r+s+nip+.');
        Cell('n', 'Uq', 'H', false, 'ipHHUH!B');
        Cell('n', 'Uq', '', true, 'ipH+H+U+H+q+nip+.');
        Cell('n', 'Co', 'H', false, 'ipHCipH!B');
        Cell('n', 'Co', '', true, 'ipH+Cip+H+oip+nip+.');
        Cell('n', 'CU', 'H', false, 'ipHCipH!B');
        Cell('n', 'CU', '', true, 'ipH+Cip+H+U+nip+.');
        Cell('n', 'CX', 'H', false, 'ipHCipH!B');
        Cell('n', 'CX', '', true, 'ipH+Cip+H-X-nip+.');
        Cell('n', 'CW', 'H', false, 'ipHCipH!B');
        Cell('n', 'CW', '', true, 'ipH+Cip+H-W-nip+.');
        Cell('n', 'CS', 'H', false, 'ipHCiprSn.');
        Cell('n', 'CS', '', true, 'ipH+Cip+rS+nip+.');
        Cell('n', 'Cs', 'H', false, 'ipHCipr+sn.');
        Cell('n', 'Cs', '', true, 'ipH+Cip+r+s+nip+.');
        Cell('n', 'Cq', 'H', false, 'ipHCipH!B');
        Cell('n', 'Cq', '', true, 'ipH+Cip+H+q+nip+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Second_n_1()
    begin
        Cell('n', '>o', 'H', false, 'ipHipH!B');
        Cell('n', '>o', '', true, 'ipH+ipH+oip+nip+.');
        Cell('n', '>U', 'H', false, 'ipHipH!B');
        Cell('n', '>U', '', true, 'ipH+ipH+U+nip+.');
        Cell('n', '>X', 'H', false, 'ipHipH!B');
        Cell('n', '>X', '', true, 'ipH+ipH-X-nip+.');
        Cell('n', '>W', 'H', false, 'ipHipH!B');
        Cell('n', '>W', '', true, 'ipH+ipH-W-nip+.');
        Cell('n', '>S', 'H', false, 'ipHiprSn.');
        Cell('n', '>S', '', true, 'ipH+iprS+nip+.');
        Cell('n', '>s', 'H', false, 'ipHipr+sn.');
        Cell('n', '>s', '', true, 'ipH+ipr+s+nip+.');
        Cell('n', '>q', 'H', false, 'ipHipH!B');
        Cell('n', '>q', '', true, 'ipH+ipH+q+nip+.');
        Cell('n', '>1o', 'H', false, 'ipHip1H!B');
        Cell('n', '>1o', '', true, 'ipH+ip1+H+oip+nip+.');
        Cell('n', '>1U', 'H', false, 'ipHip1H!B');
        Cell('n', '>1U', '', true, 'ipH+ip1+H+U+nip+.');
        Cell('n', '>1X', 'H', false, 'ipHip1H!B');
        Cell('n', '>1X', '', true, 'ipH+ip1+H-X-nip+.');
        Cell('n', '>1W', 'H', false, 'ipHip1H!B');
        Cell('n', '>1W', '', true, 'ipH+ip1+H-W-nip+.');
        Cell('n', '>1S', 'H', false, 'ipHip1rSn.');
        Cell('n', '>1S', '', true, 'ipH+ip1+rS+nip+.');
        Cell('n', '>1s', 'H', false, 'ipHip1r+sn.');
        Cell('n', '>1s', '', true, 'ipH+ip1+r+s+nip+.');
        Cell('n', '>1q', 'H', false, 'ipHip1H!B');
        Cell('n', '>1q', '', true, 'ipH+ip1+H+q+nip+.');
        Cell('n', '>0o', 'H', false, 'ipHip0H!B');
        Cell('n', '>0o', '', true, 'ipH+ip0-H-oip+nip+.');
        Cell('n', '>0U', 'H', false, 'ipHip0H!B');
        Cell('n', '>0U', '', true, 'ipH+ip0-H-U-nip+.');
        Cell('n', '>0X', 'H', false, 'ipHip0H!B');
        Cell('n', '>0X', '', true, 'ipH+ip0-H-X-nip+.');
        Cell('n', '>0W', 'H', false, 'ipHip0H!B');
        Cell('n', '>0W', '', true, 'ipH+ip0-H-W-nip+.');
        Cell('n', '>0S', 'H', false, 'ipHip0rSn.');
        Cell('n', '>0S', '', true, 'ipH+ip0-rS-nip+.');
        Cell('n', '>0s', 'H', false, 'ipHip0r+sn.');
        Cell('n', '>0s', '', true, 'ipH+ip0-r+s-nip+.');
        Cell('n', '>0q', 'H', false, 'ipHip0H!B');
        Cell('n', '>0q', '', true, 'ipH+ip0-H+q+nip+.');
        Cell('n', '>Xo', 'H', false, 'ipHipHXH!B');
        Cell('n', '>Xo', '', true, 'ipH+ipH-X-H-oip+nip+.');
        Cell('n', '>XU', 'H', false, 'ipHipHXH!B');
        Cell('n', '>XU', '', true, 'ipH+ipH-X-H-U-nip+.');
        Cell('n', '>XX', 'H', false, 'ipHipHXH!B');
        Cell('n', '>XX', '', true, 'ipH+ipH-X-H-X-nip+.');
        Cell('n', '>XW', 'H', false, 'ipHipHXH!B');
        Cell('n', '>XW', '', true, 'ipH+ipH-X-H-W-nip+.');
        Cell('n', '>XS', 'H', false, 'ipHipHXrSn.');
        Cell('n', '>XS', '', true, 'ipH+ipH-X-rS-nip+.');
        Cell('n', '>Xs', 'H', false, 'ipHipHXr+sn.');
        Cell('n', '>Xs', '', true, 'ipH+ipH-X-r+s-nip+.');
        Cell('n', '>Xq', 'H', false, 'ipHipHXH!B');
        Cell('n', '>Xq', '', true, 'ipH+ipH-X-H+q+nip+.');
        Cell('n', '>Wo', 'H', false, 'ipHipHWH!B');
        Cell('n', '>Wo', '', true, 'ipH+ipH-W-H-oip+nip+.');
        Cell('n', '>WU', 'H', false, 'ipHipHWH!B');
        Cell('n', '>WU', '', true, 'ipH+ipH-W-H-U-nip+.');
        Cell('n', '>WX', 'H', false, 'ipHipHWH!B');
        Cell('n', '>WX', '', true, 'ipH+ipH-W-H-X-nip+.');
        Cell('n', '>WW', 'H', false, 'ipHipHWH!B');
        Cell('n', '>WW', '', true, 'ipH+ipH-W-H-W-nip+.');
        Cell('n', '>WS', 'H', false, 'ipHipHWrSn.');
        Cell('n', '>WS', '', true, 'ipH+ipH-W-rS-nip+.');
        Cell('n', '>Ws', 'H', false, 'ipHipHWr+sn.');
        Cell('n', '>Ws', '', true, 'ipH+ipH-W-r+s-nip+.');
        Cell('n', '>Wq', 'H', false, 'ipHipHWH!B');
        Cell('n', '>Wq', '', true, 'ipH+ipH-W-H+q+nip+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Second_n_2()
    begin
        Cell('n', '>So', 'H', false, 'ipHiprSH!B');
        Cell('n', '>So', '', true, 'ipH+iprS+H+oip+nip+.');
        Cell('n', '>SU', 'H', false, 'ipHiprSH!B');
        Cell('n', '>SU', '', true, 'ipH+iprS+H+U+nip+.');
        Cell('n', '>SX', 'H', false, 'ipHiprSH!B');
        Cell('n', '>SX', '', true, 'ipH+iprS+H-X-nip+.');
        Cell('n', '>SW', 'H', false, 'ipHiprSH!B');
        Cell('n', '>SW', '', true, 'ipH+iprS+H-W-nip+.');
        Cell('n', '>SS', 'H', false, 'ipHiprS!R');
        Cell('n', '>SS', '', true, 'ipH+iprS+!Rip+');
        Cell('n', '>Ss', 'H', false, 'ipHiprS-sn.');
        Cell('n', '>Ss', '', true, 'ipH+iprS+-s+nip+.');
        Cell('n', '>Sq', 'H', false, 'ipHiprSH!B');
        Cell('n', '>Sq', '', true, 'ipH+iprS+H+q+nip+.');
        Cell('n', '>qo', 'H', false, 'ipHipHqH!B');
        Cell('n', '>qo', '', true, 'ipH+ipH+q+H+oip+nip+.');
        Cell('n', '>qU', 'H', false, 'ipHipHqH!B');
        Cell('n', '>qU', '', true, 'ipH+ipH+q+H+U+nip+.');
        Cell('n', '>qX', 'H', false, 'ipHipHqH!B');
        Cell('n', '>qX', '', true, 'ipH+ipH+q+H-X-nip+.');
        Cell('n', '>qW', 'H', false, 'ipHipHqH!B');
        Cell('n', '>qW', '', true, 'ipH+ipH+q+H-W-nip+.');
        Cell('n', '>qS', 'H', false, 'ipHipHqrSn.');
        Cell('n', '>qS', '', true, 'ipH+ipH+q+rS+nip+.');
        Cell('n', '>qs', 'H', false, 'ipHipHqr+sn.');
        Cell('n', '>qs', '', true, 'ipH+ipH+q+r+s+nip+.');
        Cell('n', '>qq', 'H', false, 'ipHipHqH!B');
        Cell('n', '>qq', '', true, 'ipH+ipH+q+H+q+nip+.');
        Cell('n', '>oo', 'H', false, 'ipHipHoipH!B');
        Cell('n', '>oo', '', true, 'ipH+ipH+oip+H+oip+nip+.');
        Cell('n', '>oU', 'H', false, 'ipHipHoipH!B');
        Cell('n', '>oU', '', true, 'ipH+ipH+oip+H+U+nip+.');
        Cell('n', '>oX', 'H', false, 'ipHipHoipH!B');
        Cell('n', '>oX', '', true, 'ipH+ipH+oip+H-X-nip+.');
        Cell('n', '>oW', 'H', false, 'ipHipHoipH!B');
        Cell('n', '>oW', '', true, 'ipH+ipH+oip+H-W-nip+.');
        Cell('n', '>oS', 'H', false, 'ipHipHoiprSn.');
        Cell('n', '>oS', '', true, 'ipH+ipH+oip+rS+nip+.');
        Cell('n', '>os', 'H', false, 'ipHipHoipr+sn.');
        Cell('n', '>os', '', true, 'ipH+ipH+oip+r+s+nip+.');
        Cell('n', '>oq', 'H', false, 'ipHipHoipH!B');
        Cell('n', '>oq', '', true, 'ipH+ipH+oip+H+q+nip+.');
        Cell('n', '>Uo', 'H', false, 'ipHipHUH!B');
        Cell('n', '>Uo', '', true, 'ipH+ipH+U+H+oip+nip+.');
        Cell('n', '>UU', 'H', false, 'ipHipHUH!B');
        Cell('n', '>UU', '', true, 'ipH+ipH+U+H+U+nip+.');
        Cell('n', '>UX', 'H', false, 'ipHipHUH!B');
        Cell('n', '>UX', '', true, 'ipH+ipH+U+H-X-nip+.');
        Cell('n', '>UW', 'H', false, 'ipHipHUH!B');
        Cell('n', '>UW', '', true, 'ipH+ipH+U+H-W-nip+.');
        Cell('n', '>US', 'H', false, 'ipHipHUrSn.');
        Cell('n', '>US', '', true, 'ipH+ipH+U+rS+nip+.');
        Cell('n', '>Us', 'H', false, 'ipHipHUr+sn.');
        Cell('n', '>Us', '', true, 'ipH+ipH+U+r+s+nip+.');
        Cell('n', '>Uq', 'H', false, 'ipHipHUH!B');
        Cell('n', '>Uq', '', true, 'ipH+ipH+U+H+q+nip+.');
        Cell('n', '>Co', 'H', false, 'ipHCipH!B');
        Cell('n', '>Co', '', true, 'ipH+Cip+H+oip+nip+.');
        Cell('n', '>CU', 'H', false, 'ipHCipH!B');
        Cell('n', '>CU', '', true, 'ipH+Cip+H+U+nip+.');
        Cell('n', '>CX', 'H', false, 'ipHCipH!B');
        Cell('n', '>CX', '', true, 'ipH+Cip+H-X-nip+.');
        Cell('n', '>CW', 'H', false, 'ipHCipH!B');
        Cell('n', '>CW', '', true, 'ipH+Cip+H-W-nip+.');
        Cell('n', '>CS', 'H', false, 'ipHCiprSn.');
        Cell('n', '>CS', '', true, 'ipH+Cip+rS+nip+.');
        Cell('n', '>Cs', 'H', false, 'ipHCipr+sn.');
        Cell('n', '>Cs', '', true, 'ipH+Cip+r+s+nip+.');
        Cell('n', '>Cq', 'H', false, 'ipHCipH!B');
        Cell('n', '>Cq', '', true, 'ipH+Cip+H+q+nip+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Handed_f_1()
    begin
        Cell('f', 'o', 'H', false, 'ipHHwof.');
        Cell('f', 'o', '', true, 'ipH-H-oip+fip+.');
        Cell('f', 'U', 'H', false, 'ipHHwUf.');
        Cell('f', 'U', '', true, 'ipH-H-U-fip+.');
        Cell('f', 'X', 'H', false, 'ipHHwXf.');
        Cell('f', 'X', '', true, 'ipH-H-X-fip+.');
        Cell('f', 'W', 'H', false, 'ipHHwWf.');
        Cell('f', 'W', '', true, 'ipH-H-W-fip+.');
        Cell('f', 'S', 'H', false, 'ipHrSf.');
        Cell('f', 'S', '', true, 'ipH-rS-fip+.');
        Cell('f', 's', 'H', false, 'ipHr+sf.');
        Cell('f', 's', '', true, 'ipH-r+s-fip+.');
        Cell('f', 'q', 'H', false, 'ipHH!B');
        Cell('f', 'q', '', true, 'ipH-H+q+fip+.');
        Cell('f', '1o', 'H', false, 'ipH1H!B');
        Cell('f', '1o', '', true, 'ipH-1+H+oip+fip+.');
        Cell('f', '1U', 'H', false, 'ipH1H!B');
        Cell('f', '1U', '', true, 'ipH-1+H+U+fip+.');
        Cell('f', '1X', 'H', false, 'ipH1HwXf.');
        Cell('f', '1X', '', true, 'ipH-1+H-X-fip+.');
        Cell('f', '1W', 'H', false, 'ipH1HwWf.');
        Cell('f', '1W', '', true, 'ipH-1+H-W-fip+.');
        Cell('f', '1S', 'H', false, 'ipH1rSf.');
        Cell('f', '1S', '', true, 'ipH-1+rS+fip+.');
        Cell('f', '1s', 'H', false, 'ipH1r+sf.');
        Cell('f', '1s', '', true, 'ipH-1+r+s+fip+.');
        Cell('f', '1q', 'H', false, 'ipH1H!B');
        Cell('f', '1q', '', true, 'ipH-1+H+q+fip+.');
        Cell('f', '0o', 'H', false, 'ipH0Hwof.');
        Cell('f', '0o', '', true, 'ipH-0-H-oip+fip+.');
        Cell('f', '0U', 'H', false, 'ipH0HwUf.');
        Cell('f', '0U', '', true, 'ipH-0-H-U-fip+.');
        Cell('f', '0X', 'H', false, 'ipH0HwXf.');
        Cell('f', '0X', '', true, 'ipH-0-H-X-fip+.');
        Cell('f', '0W', 'H', false, 'ipH0HwWf.');
        Cell('f', '0W', '', true, 'ipH-0-H-W-fip+.');
        Cell('f', '0S', 'H', false, 'ipH0rSf.');
        Cell('f', '0S', '', true, 'ipH-0-rS-fip+.');
        Cell('f', '0s', 'H', false, 'ipH0r+sf.');
        Cell('f', '0s', '', true, 'ipH-0-r+s-fip+.');
        Cell('f', '0q', 'H', false, 'ipH0H!B');
        Cell('f', '0q', '', true, 'ipH-0-H+q+fip+.');
        Cell('f', 'Xo', 'H', false, 'ipHHXHwof.');
        Cell('f', 'Xo', '', true, 'ipH-H-X-H-oip+fip+.');
        Cell('f', 'XU', 'H', false, 'ipHHXHwUf.');
        Cell('f', 'XU', '', true, 'ipH-H-X-H-U-fip+.');
        Cell('f', 'XX', 'H', false, 'ipHHXHwXf.');
        Cell('f', 'XX', '', true, 'ipH-H-X-H-X-fip+.');
        Cell('f', 'XW', 'H', false, 'ipHHXHwWf.');
        Cell('f', 'XW', '', true, 'ipH-H-X-H-W-fip+.');
        Cell('f', 'XS', 'H', false, 'ipHHXrSf.');
        Cell('f', 'XS', '', true, 'ipH-H-X-rS-fip+.');
        Cell('f', 'Xs', 'H', false, 'ipHHXr+sf.');
        Cell('f', 'Xs', '', true, 'ipH-H-X-r+s-fip+.');
        Cell('f', 'Xq', 'H', false, 'ipHHXH!B');
        Cell('f', 'Xq', '', true, 'ipH-H-X-H+q+fip+.');
        Cell('f', 'Wo', 'H', false, 'ipHHWHwof.');
        Cell('f', 'Wo', '', true, 'ipH-H-W-H-oip+fip+.');
        Cell('f', 'WU', 'H', false, 'ipHHWHwUf.');
        Cell('f', 'WU', '', true, 'ipH-H-W-H-U-fip+.');
        Cell('f', 'WX', 'H', false, 'ipHHWHwXf.');
        Cell('f', 'WX', '', true, 'ipH-H-W-H-X-fip+.');
        Cell('f', 'WW', 'H', false, 'ipHHWHwWf.');
        Cell('f', 'WW', '', true, 'ipH-H-W-H-W-fip+.');
        Cell('f', 'WS', 'H', false, 'ipHHWrSf.');
        Cell('f', 'WS', '', true, 'ipH-H-W-rS-fip+.');
        Cell('f', 'Ws', 'H', false, 'ipHHWr+sf.');
        Cell('f', 'Ws', '', true, 'ipH-H-W-r+s-fip+.');
        Cell('f', 'Wq', 'H', false, 'ipHHWH!B');
        Cell('f', 'Wq', '', true, 'ipH-H-W-H+q+fip+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Handed_f_2()
    begin
        Cell('f', 'So', 'H', false, 'ipHrSHwof.');
        Cell('f', 'So', '', true, 'ipH-rS-H-oip+fip+.');
        Cell('f', 'SU', 'H', false, 'ipHrSHwUf.');
        Cell('f', 'SU', '', true, 'ipH-rS-H-U-fip+.');
        Cell('f', 'SX', 'H', false, 'ipHrSHwXf.');
        Cell('f', 'SX', '', true, 'ipH-rS-H-X-fip+.');
        Cell('f', 'SW', 'H', false, 'ipHrSHwWf.');
        Cell('f', 'SW', '', true, 'ipH-rS-H-W-fip+.');
        Cell('f', 'SS', 'H', false, 'ipHrS!R');
        Cell('f', 'SS', '', true, 'ipH-rS-!Rip+');
        Cell('f', 'Ss', 'H', false, 'ipHrS-sf.');
        Cell('f', 'Ss', '', true, 'ipH-rS--s-fip+.');
        Cell('f', 'Sq', 'H', false, 'ipHrSH!B');
        Cell('f', 'Sq', '', true, 'ipH-rS-H+q+fip+.');
        Cell('f', 'qo', 'H', false, 'ipHHqH!B');
        Cell('f', 'qo', '', true, 'ipH-H+q+H+oip+fip+.');
        Cell('f', 'qU', 'H', false, 'ipHHqH!B');
        Cell('f', 'qU', '', true, 'ipH-H+q+H+U+fip+.');
        Cell('f', 'qX', 'H', false, 'ipHHqHwXf.');
        Cell('f', 'qX', '', true, 'ipH-H+q+H-X-fip+.');
        Cell('f', 'qW', 'H', false, 'ipHHqHwWf.');
        Cell('f', 'qW', '', true, 'ipH-H+q+H-W-fip+.');
        Cell('f', 'qS', 'H', false, 'ipHHqrSf.');
        Cell('f', 'qS', '', true, 'ipH-H+q+rS+fip+.');
        Cell('f', 'qs', 'H', false, 'ipHHqr+sf.');
        Cell('f', 'qs', '', true, 'ipH-H+q+r+s+fip+.');
        Cell('f', 'qq', 'H', false, 'ipHHqH!B');
        Cell('f', 'qq', '', true, 'ipH-H+q+H+q+fip+.');
        Cell('f', 'oo', 'H', false, 'ipHHoipH!B');
        Cell('f', 'oo', '', true, 'ipH-H-oip+H+oip+fip+.');
        Cell('f', 'oU', 'H', false, 'ipHHoipH!B');
        Cell('f', 'oU', '', true, 'ipH-H-oip+H+U+fip+.');
        Cell('f', 'oX', 'H', false, 'ipHHoipHwXf.');
        Cell('f', 'oX', '', true, 'ipH-H-oip+H-X-fip+.');
        Cell('f', 'oW', 'H', false, 'ipHHoipHwWf.');
        Cell('f', 'oW', '', true, 'ipH-H-oip+H-W-fip+.');
        Cell('f', 'oS', 'H', false, 'ipHHoiprSf.');
        Cell('f', 'oS', '', true, 'ipH-H-oip+rS+fip+.');
        Cell('f', 'os', 'H', false, 'ipHHoipr+sf.');
        Cell('f', 'os', '', true, 'ipH-H-oip+r+s+fip+.');
        Cell('f', 'oq', 'H', false, 'ipHHoipH!B');
        Cell('f', 'oq', '', true, 'ipH-H-oip+H+q+fip+.');
        Cell('f', 'Uo', 'H', false, 'ipHHUHwof.');
        Cell('f', 'Uo', '', true, 'ipH-H-U-H-oip+fip+.');
        Cell('f', 'UU', 'H', false, 'ipHHUHwUf.');
        Cell('f', 'UU', '', true, 'ipH-H-U-H-U-fip+.');
        Cell('f', 'UX', 'H', false, 'ipHHUHwXf.');
        Cell('f', 'UX', '', true, 'ipH-H-U-H-X-fip+.');
        Cell('f', 'UW', 'H', false, 'ipHHUHwWf.');
        Cell('f', 'UW', '', true, 'ipH-H-U-H-W-fip+.');
        Cell('f', 'US', 'H', false, 'ipHHUrSf.');
        Cell('f', 'US', '', true, 'ipH-H-U-rS-fip+.');
        Cell('f', 'Us', 'H', false, 'ipHHUr+sf.');
        Cell('f', 'Us', '', true, 'ipH-H-U-r+s-fip+.');
        Cell('f', 'Uq', 'H', false, 'ipHHUH!B');
        Cell('f', 'Uq', '', true, 'ipH-H-U-H+q+fip+.');
        Cell('f', 'Co', 'H', false, 'ipHCipH!B');
        Cell('f', 'Co', '', true, 'ipH-Cip+H+oip+fip+.');
        Cell('f', 'CU', 'H', false, 'ipHCipH!B');
        Cell('f', 'CU', '', true, 'ipH-Cip+H+U+fip+.');
        Cell('f', 'CX', 'H', false, 'ipHCipHwXf.');
        Cell('f', 'CX', '', true, 'ipH-Cip+H-X-fip+.');
        Cell('f', 'CW', 'H', false, 'ipHCipHwWf.');
        Cell('f', 'CW', '', true, 'ipH-Cip+H-W-fip+.');
        Cell('f', 'CS', 'H', false, 'ipHCiprSf.');
        Cell('f', 'CS', '', true, 'ipH-Cip+rS+fip+.');
        Cell('f', 'Cs', 'H', false, 'ipHCipr+sf.');
        Cell('f', 'Cs', '', true, 'ipH-Cip+r+s+fip+.');
        Cell('f', 'Cq', 'H', false, 'ipHCipH!B');
        Cell('f', 'Cq', '', true, 'ipH-Cip+H+q+fip+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Second_f_1()
    begin
        Cell('f', '>o', 'H', false, 'ipHipH!B');
        Cell('f', '>o', '', true, 'ipH-ipH+oip+fip+.');
        Cell('f', '>U', 'H', false, 'ipHipH!B');
        Cell('f', '>U', '', true, 'ipH-ipH+U+fip+.');
        Cell('f', '>X', 'H', false, 'ipHipHwXf.');
        Cell('f', '>X', '', true, 'ipH-ipH-X-fip+.');
        Cell('f', '>W', 'H', false, 'ipHipHwWf.');
        Cell('f', '>W', '', true, 'ipH-ipH-W-fip+.');
        Cell('f', '>S', 'H', false, 'ipHiprSf.');
        Cell('f', '>S', '', true, 'ipH-iprS+fip+.');
        Cell('f', '>s', 'H', false, 'ipHipr+sf.');
        Cell('f', '>s', '', true, 'ipH-ipr+s+fip+.');
        Cell('f', '>q', 'H', false, 'ipHipH!B');
        Cell('f', '>q', '', true, 'ipH-ipH+q+fip+.');
        Cell('f', '>1o', 'H', false, 'ipHip1H!B');
        Cell('f', '>1o', '', true, 'ipH-ip1+H+oip+fip+.');
        Cell('f', '>1U', 'H', false, 'ipHip1H!B');
        Cell('f', '>1U', '', true, 'ipH-ip1+H+U+fip+.');
        Cell('f', '>1X', 'H', false, 'ipHip1HwXf.');
        Cell('f', '>1X', '', true, 'ipH-ip1+H-X-fip+.');
        Cell('f', '>1W', 'H', false, 'ipHip1HwWf.');
        Cell('f', '>1W', '', true, 'ipH-ip1+H-W-fip+.');
        Cell('f', '>1S', 'H', false, 'ipHip1rSf.');
        Cell('f', '>1S', '', true, 'ipH-ip1+rS+fip+.');
        Cell('f', '>1s', 'H', false, 'ipHip1r+sf.');
        Cell('f', '>1s', '', true, 'ipH-ip1+r+s+fip+.');
        Cell('f', '>1q', 'H', false, 'ipHip1H!B');
        Cell('f', '>1q', '', true, 'ipH-ip1+H+q+fip+.');
        Cell('f', '>0o', 'H', false, 'ipHip0Hwof.');
        Cell('f', '>0o', '', true, 'ipH-ip0-H-oip+fip+.');
        Cell('f', '>0U', 'H', false, 'ipHip0HwUf.');
        Cell('f', '>0U', '', true, 'ipH-ip0-H-U-fip+.');
        Cell('f', '>0X', 'H', false, 'ipHip0HwXf.');
        Cell('f', '>0X', '', true, 'ipH-ip0-H-X-fip+.');
        Cell('f', '>0W', 'H', false, 'ipHip0HwWf.');
        Cell('f', '>0W', '', true, 'ipH-ip0-H-W-fip+.');
        Cell('f', '>0S', 'H', false, 'ipHip0rSf.');
        Cell('f', '>0S', '', true, 'ipH-ip0-rS-fip+.');
        Cell('f', '>0s', 'H', false, 'ipHip0r+sf.');
        Cell('f', '>0s', '', true, 'ipH-ip0-r+s-fip+.');
        Cell('f', '>0q', 'H', false, 'ipHip0H!B');
        Cell('f', '>0q', '', true, 'ipH-ip0-H+q+fip+.');
        Cell('f', '>Xo', 'H', false, 'ipHipHXHwof.');
        Cell('f', '>Xo', '', true, 'ipH-ipH-X-H-oip+fip+.');
        Cell('f', '>XU', 'H', false, 'ipHipHXHwUf.');
        Cell('f', '>XU', '', true, 'ipH-ipH-X-H-U-fip+.');
        Cell('f', '>XX', 'H', false, 'ipHipHXHwXf.');
        Cell('f', '>XX', '', true, 'ipH-ipH-X-H-X-fip+.');
        Cell('f', '>XW', 'H', false, 'ipHipHXHwWf.');
        Cell('f', '>XW', '', true, 'ipH-ipH-X-H-W-fip+.');
        Cell('f', '>XS', 'H', false, 'ipHipHXrSf.');
        Cell('f', '>XS', '', true, 'ipH-ipH-X-rS-fip+.');
        Cell('f', '>Xs', 'H', false, 'ipHipHXr+sf.');
        Cell('f', '>Xs', '', true, 'ipH-ipH-X-r+s-fip+.');
        Cell('f', '>Xq', 'H', false, 'ipHipHXH!B');
        Cell('f', '>Xq', '', true, 'ipH-ipH-X-H+q+fip+.');
        Cell('f', '>Wo', 'H', false, 'ipHipHWHwof.');
        Cell('f', '>Wo', '', true, 'ipH-ipH-W-H-oip+fip+.');
        Cell('f', '>WU', 'H', false, 'ipHipHWHwUf.');
        Cell('f', '>WU', '', true, 'ipH-ipH-W-H-U-fip+.');
        Cell('f', '>WX', 'H', false, 'ipHipHWHwXf.');
        Cell('f', '>WX', '', true, 'ipH-ipH-W-H-X-fip+.');
        Cell('f', '>WW', 'H', false, 'ipHipHWHwWf.');
        Cell('f', '>WW', '', true, 'ipH-ipH-W-H-W-fip+.');
        Cell('f', '>WS', 'H', false, 'ipHipHWrSf.');
        Cell('f', '>WS', '', true, 'ipH-ipH-W-rS-fip+.');
        Cell('f', '>Ws', 'H', false, 'ipHipHWr+sf.');
        Cell('f', '>Ws', '', true, 'ipH-ipH-W-r+s-fip+.');
        Cell('f', '>Wq', 'H', false, 'ipHipHWH!B');
        Cell('f', '>Wq', '', true, 'ipH-ipH-W-H+q+fip+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Second_f_2()
    begin
        Cell('f', '>So', 'H', false, 'ipHiprSH!B');
        Cell('f', '>So', '', true, 'ipH-iprS+H+oip+fip+.');
        Cell('f', '>SU', 'H', false, 'ipHiprSH!B');
        Cell('f', '>SU', '', true, 'ipH-iprS+H+U+fip+.');
        Cell('f', '>SX', 'H', false, 'ipHiprSHwXf.');
        Cell('f', '>SX', '', true, 'ipH-iprS+H-X-fip+.');
        Cell('f', '>SW', 'H', false, 'ipHiprSHwWf.');
        Cell('f', '>SW', '', true, 'ipH-iprS+H-W-fip+.');
        Cell('f', '>SS', 'H', false, 'ipHiprS!R');
        Cell('f', '>SS', '', true, 'ipH-iprS+!Rip+');
        Cell('f', '>Ss', 'H', false, 'ipHiprS-sf.');
        Cell('f', '>Ss', '', true, 'ipH-iprS+-s+fip+.');
        Cell('f', '>Sq', 'H', false, 'ipHiprSH!B');
        Cell('f', '>Sq', '', true, 'ipH-iprS+H+q+fip+.');
        Cell('f', '>qo', 'H', false, 'ipHipHqH!B');
        Cell('f', '>qo', '', true, 'ipH-ipH+q+H+oip+fip+.');
        Cell('f', '>qU', 'H', false, 'ipHipHqH!B');
        Cell('f', '>qU', '', true, 'ipH-ipH+q+H+U+fip+.');
        Cell('f', '>qX', 'H', false, 'ipHipHqHwXf.');
        Cell('f', '>qX', '', true, 'ipH-ipH+q+H-X-fip+.');
        Cell('f', '>qW', 'H', false, 'ipHipHqHwWf.');
        Cell('f', '>qW', '', true, 'ipH-ipH+q+H-W-fip+.');
        Cell('f', '>qS', 'H', false, 'ipHipHqrSf.');
        Cell('f', '>qS', '', true, 'ipH-ipH+q+rS+fip+.');
        Cell('f', '>qs', 'H', false, 'ipHipHqr+sf.');
        Cell('f', '>qs', '', true, 'ipH-ipH+q+r+s+fip+.');
        Cell('f', '>qq', 'H', false, 'ipHipHqH!B');
        Cell('f', '>qq', '', true, 'ipH-ipH+q+H+q+fip+.');
        Cell('f', '>oo', 'H', false, 'ipHipHoipH!B');
        Cell('f', '>oo', '', true, 'ipH-ipH+oip+H+oip+fip+.');
        Cell('f', '>oU', 'H', false, 'ipHipHoipH!B');
        Cell('f', '>oU', '', true, 'ipH-ipH+oip+H+U+fip+.');
        Cell('f', '>oX', 'H', false, 'ipHipHoipHwXf.');
        Cell('f', '>oX', '', true, 'ipH-ipH+oip+H-X-fip+.');
        Cell('f', '>oW', 'H', false, 'ipHipHoipHwWf.');
        Cell('f', '>oW', '', true, 'ipH-ipH+oip+H-W-fip+.');
        Cell('f', '>oS', 'H', false, 'ipHipHoiprSf.');
        Cell('f', '>oS', '', true, 'ipH-ipH+oip+rS+fip+.');
        Cell('f', '>os', 'H', false, 'ipHipHoipr+sf.');
        Cell('f', '>os', '', true, 'ipH-ipH+oip+r+s+fip+.');
        Cell('f', '>oq', 'H', false, 'ipHipHoipH!B');
        Cell('f', '>oq', '', true, 'ipH-ipH+oip+H+q+fip+.');
        Cell('f', '>Uo', 'H', false, 'ipHipHUH!B');
        Cell('f', '>Uo', '', true, 'ipH-ipH+U+H+oip+fip+.');
        Cell('f', '>UU', 'H', false, 'ipHipHUH!B');
        Cell('f', '>UU', '', true, 'ipH-ipH+U+H+U+fip+.');
        Cell('f', '>UX', 'H', false, 'ipHipHUHwXf.');
        Cell('f', '>UX', '', true, 'ipH-ipH+U+H-X-fip+.');
        Cell('f', '>UW', 'H', false, 'ipHipHUHwWf.');
        Cell('f', '>UW', '', true, 'ipH-ipH+U+H-W-fip+.');
        Cell('f', '>US', 'H', false, 'ipHipHUrSf.');
        Cell('f', '>US', '', true, 'ipH-ipH+U+rS+fip+.');
        Cell('f', '>Us', 'H', false, 'ipHipHUr+sf.');
        Cell('f', '>Us', '', true, 'ipH-ipH+U+r+s+fip+.');
        Cell('f', '>Uq', 'H', false, 'ipHipHUH!B');
        Cell('f', '>Uq', '', true, 'ipH-ipH+U+H+q+fip+.');
        Cell('f', '>Co', 'H', false, 'ipHCipH!B');
        Cell('f', '>Co', '', true, 'ipH-Cip+H+oip+fip+.');
        Cell('f', '>CU', 'H', false, 'ipHCipH!B');
        Cell('f', '>CU', '', true, 'ipH-Cip+H+U+fip+.');
        Cell('f', '>CX', 'H', false, 'ipHCipHwXf.');
        Cell('f', '>CX', '', true, 'ipH-Cip+H-X-fip+.');
        Cell('f', '>CW', 'H', false, 'ipHCipHwWf.');
        Cell('f', '>CW', '', true, 'ipH-Cip+H-W-fip+.');
        Cell('f', '>CS', 'H', false, 'ipHCiprSf.');
        Cell('f', '>CS', '', true, 'ipH-Cip+rS+fip+.');
        Cell('f', '>Cs', 'H', false, 'ipHCipr+sf.');
        Cell('f', '>Cs', '', true, 'ipH-Cip+r+s+fip+.');
        Cell('f', '>Cq', 'H', false, 'ipHCipH!B');
        Cell('f', '>Cq', '', true, 'ipH-Cip+H+q+fip+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Entry_1()
    begin
        Cell('t', 'o', 'H', false, 'ipHH!B');
        Cell('t', 'o', '', true, 'ipH+H+oip+tip+.');
        Cell('t', 'U', 'H', false, 'ipHH!B');
        Cell('t', 'U', '', true, 'ipH+H+U+tip+.');
        Cell('t', 'Xo', 'H', false, 'ipHHXH!B');
        Cell('t', 'Xo', '', true, 'ipH+H-X-H-oip+tip+.');
        Cell('t', 'XU', 'H', false, 'ipHHXH!B');
        Cell('t', 'XU', '', true, 'ipH+H-X-H-U-tip+.');
        Cell('t', 'Wo', 'H', false, 'ipHHWH!B');
        Cell('t', 'Wo', '', true, 'ipH+H-W-H-oip+tip+.');
        Cell('t', 'WU', 'H', false, 'ipHHWH!B');
        Cell('t', 'WU', '', true, 'ipH+H-W-H-U-tip+.');
        Cell('t', 'So', 'H', false, 'ipHrSH!B');
        Cell('t', 'So', '', true, 'ipH+rS+H+oip+tip+.');
        Cell('t', 'SU', 'H', false, 'ipHrSH!B');
        Cell('t', 'SU', '', true, 'ipH+rS+H+U+tip+.');
        Cell('t', 'qo', 'H', false, 'ipHHqH!B');
        Cell('t', 'qo', '', true, 'ipH+H+q+H+oip+tip+.');
        Cell('t', 'qU', 'H', false, 'ipHHqH!B');
        Cell('t', 'qU', '', true, 'ipH+H+q+H+U+tip+.');
        Cell('t', 'oo', 'H', false, 'ipHHoipH!B');
        Cell('t', 'oo', '', true, 'ipH+H+oip+H+oip+tip+.');
        Cell('t', 'oU', 'H', false, 'ipHHoipH!B');
        Cell('t', 'oU', '', true, 'ipH+H+oip+H+U+tip+.');
        Cell('t', 'Uo', 'H', false, 'ipHHUH!B');
        Cell('t', 'Uo', '', true, 'ipH+H+U+H+oip+tip+.');
        Cell('t', 'UU', 'H', false, 'ipHHUH!B');
        Cell('t', 'UU', '', true, 'ipH+H+U+H+U+tip+.');
        Cell('U', 'o', 'H', false, 'ipHH!B');
        Cell('U', 'o', '', true, 'ipH+H+oip+U+.');
        Cell('U', 'U', 'H', false, 'ipHH!B');
        Cell('U', 'U', '', true, 'ipH+H+U+U+.');
        Cell('U', 'Xo', 'H', false, 'ipHHXH!B');
        Cell('U', 'Xo', '', true, 'ipH+H-X-H-oip+U-.');
        Cell('U', 'XU', 'H', false, 'ipHHXH!B');
        Cell('U', 'XU', '', true, 'ipH+H-X-H-U-U-.');
        Cell('U', 'Wo', 'H', false, 'ipHHWH!B');
        Cell('U', 'Wo', '', true, 'ipH+H-W-H-oip+U-.');
        Cell('U', 'WU', 'H', false, 'ipHHWH!B');
        Cell('U', 'WU', '', true, 'ipH+H-W-H-U-U-.');
        Cell('U', 'So', 'H', false, 'ipHrSH!B');
        Cell('U', 'So', '', true, 'ipH+rS+H+oip+U+.');
        Cell('U', 'SU', 'H', false, 'ipHrSH!B');
        Cell('U', 'SU', '', true, 'ipH+rS+H+U+U+.');
        Cell('U', 'qo', 'H', false, 'ipHHqH!B');
        Cell('U', 'qo', '', true, 'ipH+H+q+H+oip+U+.');
        Cell('U', 'qU', 'H', false, 'ipHHqH!B');
        Cell('U', 'qU', '', true, 'ipH+H+q+H+U+U+.');
        Cell('U', 'oo', 'H', false, 'ipHHoipH!B');
        Cell('U', 'oo', '', true, 'ipH+H+oip+H+oip+U+.');
        Cell('U', 'oU', 'H', false, 'ipHHoipH!B');
        Cell('U', 'oU', '', true, 'ipH+H+oip+H+U+U+.');
        Cell('U', 'Uo', 'H', false, 'ipHHUH!B');
        Cell('U', 'Uo', '', true, 'ipH+H+U+H+oip+U+.');
        Cell('U', 'UU', 'H', false, 'ipHHUH!B');
        Cell('U', 'UU', '', true, 'ipH+H+U+H+U+U+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Entry_2()
    begin
        Cell('1U', 'o', 'H', false, 'ip1HH!B');
        Cell('1U', 'o', '', true, 'ip1+H+H+oip+U+.');
        Cell('1U', 'U', 'H', false, 'ip1HH!B');
        Cell('1U', 'U', '', true, 'ip1+H+H+U+U+.');
        Cell('1U', 'Xo', 'H', false, 'ip1HHXH!B');
        Cell('1U', 'Xo', '', true, 'ip1+H+H-X-H-oip+U-.');
        Cell('1U', 'XU', 'H', false, 'ip1HHXH!B');
        Cell('1U', 'XU', '', true, 'ip1+H+H-X-H-U-U-.');
        Cell('1U', 'Wo', 'H', false, 'ip1HHWH!B');
        Cell('1U', 'Wo', '', true, 'ip1+H+H-W-H-oip+U-.');
        Cell('1U', 'WU', 'H', false, 'ip1HHWH!B');
        Cell('1U', 'WU', '', true, 'ip1+H+H-W-H-U-U-.');
        Cell('1U', 'So', 'H', false, 'ip1HrSH!B');
        Cell('1U', 'So', '', true, 'ip1+H+rS+H+oip+U+.');
        Cell('1U', 'SU', 'H', false, 'ip1HrSH!B');
        Cell('1U', 'SU', '', true, 'ip1+H+rS+H+U+U+.');
        Cell('1U', 'qo', 'H', false, 'ip1HHqH!B');
        Cell('1U', 'qo', '', true, 'ip1+H+H+q+H+oip+U+.');
        Cell('1U', 'qU', 'H', false, 'ip1HHqH!B');
        Cell('1U', 'qU', '', true, 'ip1+H+H+q+H+U+U+.');
        Cell('1U', 'oo', 'H', false, 'ip1HHoipH!B');
        Cell('1U', 'oo', '', true, 'ip1+H+H+oip+H+oip+U+.');
        Cell('1U', 'oU', 'H', false, 'ip1HHoipH!B');
        Cell('1U', 'oU', '', true, 'ip1+H+H+oip+H+U+U+.');
        Cell('1U', 'Uo', 'H', false, 'ip1HHUH!B');
        Cell('1U', 'Uo', '', true, 'ip1+H+H+U+H+oip+U+.');
        Cell('1U', 'UU', 'H', false, 'ip1HHUH!B');
        Cell('1U', 'UU', '', true, 'ip1+H+H+U+H+U+U+.');
        Cell('0U', 'o', 'H', false, 'ip0HHwoU.');
        Cell('0U', 'o', '', true, 'ip0-H-H-oip+U-.');
        Cell('0U', 'U', 'H', false, 'ip0HHwUU.');
        Cell('0U', 'U', '', true, 'ip0-H-H-U-U-.');
        Cell('0U', 'Xo', 'H', false, 'ip0HHXHwoU.');
        Cell('0U', 'Xo', '', true, 'ip0-H-H-X-H-oip+U-.');
        Cell('0U', 'XU', 'H', false, 'ip0HHXHwUU.');
        Cell('0U', 'XU', '', true, 'ip0-H-H-X-H-U-U-.');
        Cell('0U', 'Wo', 'H', false, 'ip0HHWHwoU.');
        Cell('0U', 'Wo', '', true, 'ip0-H-H-W-H-oip+U-.');
        Cell('0U', 'WU', 'H', false, 'ip0HHWHwUU.');
        Cell('0U', 'WU', '', true, 'ip0-H-H-W-H-U-U-.');
        Cell('0U', 'So', 'H', false, 'ip0HrSHwoU.');
        Cell('0U', 'So', '', true, 'ip0-H-rS-H-oip+U-.');
        Cell('0U', 'SU', 'H', false, 'ip0HrSHwUU.');
        Cell('0U', 'SU', '', true, 'ip0-H-rS-H-U-U-.');
        Cell('0U', 'qo', 'H', false, 'ip0HHqH!B');
        Cell('0U', 'qo', '', true, 'ip0-H-H+q+H+oip+U+.');
        Cell('0U', 'qU', 'H', false, 'ip0HHqH!B');
        Cell('0U', 'qU', '', true, 'ip0-H-H+q+H+U+U+.');
        Cell('0U', 'oo', 'H', false, 'ip0HHoipH!B');
        Cell('0U', 'oo', '', true, 'ip0-H-H-oip+H+oip+U-.');
        Cell('0U', 'oU', 'H', false, 'ip0HHoipH!B');
        Cell('0U', 'oU', '', true, 'ip0-H-H-oip+H+U+U-.');
        Cell('0U', 'Uo', 'H', false, 'ip0HHUHwoU.');
        Cell('0U', 'Uo', '', true, 'ip0-H-H-U-H-oip+U-.');
        Cell('0U', 'UU', 'H', false, 'ip0HHUHwUU.');
        Cell('0U', 'UU', '', true, 'ip0-H-H-U-H-U-U-.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Entry_3()
    begin
        Cell('r', 'o', 'H', false, 'ipHH!B');
        Cell('r', 'o', '', true, 'ipH+H+oip+rip+.');
        Cell('r', 'U', 'H', false, 'ipHH!B');
        Cell('r', 'U', '', true, 'ipH+H+U+rip+.');
        Cell('r', 'Xo', 'H', false, 'ipHHXH!B');
        Cell('r', 'Xo', '', true, 'ipH+H-X-H-oip+rip+.');
        Cell('r', 'XU', 'H', false, 'ipHHXH!B');
        Cell('r', 'XU', '', true, 'ipH+H-X-H-U-rip+.');
        Cell('r', 'Wo', 'H', false, 'ipHHWH!B');
        Cell('r', 'Wo', '', true, 'ipH+H-W-H-oip+rip+.');
        Cell('r', 'WU', 'H', false, 'ipHHWH!B');
        Cell('r', 'WU', '', true, 'ipH+H-W-H-U-rip+.');
        Cell('r', 'So', 'H', false, 'ipHrSH!B');
        Cell('r', 'So', '', true, 'ipH+rS+H+oip+rip+.');
        Cell('r', 'SU', 'H', false, 'ipHrSH!B');
        Cell('r', 'SU', '', true, 'ipH+rS+H+U+rip+.');
        Cell('r', 'qo', 'H', false, 'ipHHqH!B');
        Cell('r', 'qo', '', true, 'ipH+H+q+H+oip+rip+.');
        Cell('r', 'qU', 'H', false, 'ipHHqH!B');
        Cell('r', 'qU', '', true, 'ipH+H+q+H+U+rip+.');
        Cell('r', 'oo', 'H', false, 'ipHHoipH!B');
        Cell('r', 'oo', '', true, 'ipH+H+oip+H+oip+rip+.');
        Cell('r', 'oU', 'H', false, 'ipHHoipH!B');
        Cell('r', 'oU', '', true, 'ipH+H+oip+H+U+rip+.');
        Cell('r', 'Uo', 'H', false, 'ipHHUH!B');
        Cell('r', 'Uo', '', true, 'ipH+H+U+H+oip+rip+.');
        Cell('r', 'UU', 'H', false, 'ipHHUH!B');
        Cell('r', 'UU', '', true, 'ipH+H+U+H+U+rip+.');
        Cell('g', 'o', 'H', false, 'ipHHwog.');
        Cell('g', 'o', '', true, 'ipH-H-oip+gip+.');
        Cell('g', 'U', 'H', false, 'ipHHwUg.');
        Cell('g', 'U', '', true, 'ipH-H-U-gip+.');
        Cell('g', 'Xo', 'H', false, 'ipHHXHwog.');
        Cell('g', 'Xo', '', true, 'ipH-H-X-H-oip+gip+.');
        Cell('g', 'XU', 'H', false, 'ipHHXHwUg.');
        Cell('g', 'XU', '', true, 'ipH-H-X-H-U-gip+.');
        Cell('g', 'Wo', 'H', false, 'ipHHWHwog.');
        Cell('g', 'Wo', '', true, 'ipH-H-W-H-oip+gip+.');
        Cell('g', 'WU', 'H', false, 'ipHHWHwUg.');
        Cell('g', 'WU', '', true, 'ipH-H-W-H-U-gip+.');
        Cell('g', 'So', 'H', false, 'ipHrSHwog.');
        Cell('g', 'So', '', true, 'ipH-rS-H-oip+gip+.');
        Cell('g', 'SU', 'H', false, 'ipHrSHwUg.');
        Cell('g', 'SU', '', true, 'ipH-rS-H-U-gip+.');
        Cell('g', 'qo', 'H', false, 'ipHHqH!B');
        Cell('g', 'qo', '', true, 'ipH-H+q+H+oip+gip+.');
        Cell('g', 'qU', 'H', false, 'ipHHqH!B');
        Cell('g', 'qU', '', true, 'ipH-H+q+H+U+gip+.');
        Cell('g', 'oo', 'H', false, 'ipHHoipH!B');
        Cell('g', 'oo', '', true, 'ipH-H-oip+H+oip+gip+.');
        Cell('g', 'oU', 'H', false, 'ipHHoipH!B');
        Cell('g', 'oU', '', true, 'ipH-H-oip+H+U+gip+.');
        Cell('g', 'Uo', 'H', false, 'ipHHUHwog.');
        Cell('g', 'Uo', '', true, 'ipH-H-U-H-oip+gip+.');
        Cell('g', 'UU', 'H', false, 'ipHHUHwUg.');
        Cell('g', 'UU', '', true, 'ipH-H-U-H-U-gip+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Entry_4()
    begin
        Cell('o', 'o', 'H', false, 'ipHH!B');
        Cell('o', 'o', '', true, 'ipH+H+oip+oip+.');
        Cell('o', 'U', 'H', false, 'ipHH!B');
        Cell('o', 'U', '', true, 'ipH+H+U+oip+.');
        Cell('o', 'Xo', 'H', false, 'ipHHXH!B');
        Cell('o', 'Xo', '', true, 'ipH+H-X-H-oip+oip+.');
        Cell('o', 'XU', 'H', false, 'ipHHXH!B');
        Cell('o', 'XU', '', true, 'ipH+H-X-H-U-oip+.');
        Cell('o', 'Wo', 'H', false, 'ipHHWH!B');
        Cell('o', 'Wo', '', true, 'ipH+H-W-H-oip+oip+.');
        Cell('o', 'WU', 'H', false, 'ipHHWH!B');
        Cell('o', 'WU', '', true, 'ipH+H-W-H-U-oip+.');
        Cell('o', 'So', 'H', false, 'ipHrSH!B');
        Cell('o', 'So', '', true, 'ipH+rS+H+oip+oip+.');
        Cell('o', 'SU', 'H', false, 'ipHrSH!B');
        Cell('o', 'SU', '', true, 'ipH+rS+H+U+oip+.');
        Cell('o', 'qo', 'H', false, 'ipHHqH!B');
        Cell('o', 'qo', '', true, 'ipH+H+q+H+oip+oip+.');
        Cell('o', 'qU', 'H', false, 'ipHHqH!B');
        Cell('o', 'qU', '', true, 'ipH+H+q+H+U+oip+.');
        Cell('o', 'oo', 'H', false, 'ipHHoipH!B');
        Cell('o', 'oo', '', true, 'ipH+H+oip+H+oip+oip+.');
        Cell('o', 'oU', 'H', false, 'ipHHoipH!B');
        Cell('o', 'oU', '', true, 'ipH+H+oip+H+U+oip+.');
        Cell('o', 'Uo', 'H', false, 'ipHHUH!B');
        Cell('o', 'Uo', '', true, 'ipH+H+U+H+oip+oip+.');
        Cell('o', 'UU', 'H', false, 'ipHHUH!B');
        Cell('o', 'UU', '', true, 'ipH+H+U+H+U+oip+.');
        Cell('1o', 'o', 'H', false, 'ip1HH!B');
        Cell('1o', 'o', '', true, 'ip1+H+H+oip+oip+.');
        Cell('1o', 'U', 'H', false, 'ip1HH!B');
        Cell('1o', 'U', '', true, 'ip1+H+H+U+oip+.');
        Cell('1o', 'Xo', 'H', false, 'ip1HHXH!B');
        Cell('1o', 'Xo', '', true, 'ip1+H+H-X-H-oip+oip+.');
        Cell('1o', 'XU', 'H', false, 'ip1HHXH!B');
        Cell('1o', 'XU', '', true, 'ip1+H+H-X-H-U-oip+.');
        Cell('1o', 'Wo', 'H', false, 'ip1HHWH!B');
        Cell('1o', 'Wo', '', true, 'ip1+H+H-W-H-oip+oip+.');
        Cell('1o', 'WU', 'H', false, 'ip1HHWH!B');
        Cell('1o', 'WU', '', true, 'ip1+H+H-W-H-U-oip+.');
        Cell('1o', 'So', 'H', false, 'ip1HrSH!B');
        Cell('1o', 'So', '', true, 'ip1+H+rS+H+oip+oip+.');
        Cell('1o', 'SU', 'H', false, 'ip1HrSH!B');
        Cell('1o', 'SU', '', true, 'ip1+H+rS+H+U+oip+.');
        Cell('1o', 'qo', 'H', false, 'ip1HHqH!B');
        Cell('1o', 'qo', '', true, 'ip1+H+H+q+H+oip+oip+.');
        Cell('1o', 'qU', 'H', false, 'ip1HHqH!B');
        Cell('1o', 'qU', '', true, 'ip1+H+H+q+H+U+oip+.');
        Cell('1o', 'oo', 'H', false, 'ip1HHoipH!B');
        Cell('1o', 'oo', '', true, 'ip1+H+H+oip+H+oip+oip+.');
        Cell('1o', 'oU', 'H', false, 'ip1HHoipH!B');
        Cell('1o', 'oU', '', true, 'ip1+H+H+oip+H+U+oip+.');
        Cell('1o', 'Uo', 'H', false, 'ip1HHUH!B');
        Cell('1o', 'Uo', '', true, 'ip1+H+H+U+H+oip+oip+.');
        Cell('1o', 'UU', 'H', false, 'ip1HHUH!B');
        Cell('1o', 'UU', '', true, 'ip1+H+H+U+H+U+oip+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Entry_5()
    begin
        Cell('0o', 'o', 'H', false, 'ip0HHwoo.');
        Cell('0o', 'o', '', true, 'ip0-H-H-oip+oip+.');
        Cell('0o', 'U', 'H', false, 'ip0HHwUo.');
        Cell('0o', 'U', '', true, 'ip0-H-H-U-oip+.');
        Cell('0o', 'Xo', 'H', false, 'ip0HHXHwoo.');
        Cell('0o', 'Xo', '', true, 'ip0-H-H-X-H-oip+oip+.');
        Cell('0o', 'XU', 'H', false, 'ip0HHXHwUo.');
        Cell('0o', 'XU', '', true, 'ip0-H-H-X-H-U-oip+.');
        Cell('0o', 'Wo', 'H', false, 'ip0HHWHwoo.');
        Cell('0o', 'Wo', '', true, 'ip0-H-H-W-H-oip+oip+.');
        Cell('0o', 'WU', 'H', false, 'ip0HHWHwUo.');
        Cell('0o', 'WU', '', true, 'ip0-H-H-W-H-U-oip+.');
        Cell('0o', 'So', 'H', false, 'ip0HrSHwoo.');
        Cell('0o', 'So', '', true, 'ip0-H-rS-H-oip+oip+.');
        Cell('0o', 'SU', 'H', false, 'ip0HrSHwUo.');
        Cell('0o', 'SU', '', true, 'ip0-H-rS-H-U-oip+.');
        Cell('0o', 'qo', 'H', false, 'ip0HHqH!B');
        Cell('0o', 'qo', '', true, 'ip0-H-H+q+H+oip+oip+.');
        Cell('0o', 'qU', 'H', false, 'ip0HHqH!B');
        Cell('0o', 'qU', '', true, 'ip0-H-H+q+H+U+oip+.');
        Cell('0o', 'oo', 'H', false, 'ip0HHoipH!B');
        Cell('0o', 'oo', '', true, 'ip0-H-H-oip+H+oip+oip+.');
        Cell('0o', 'oU', 'H', false, 'ip0HHoipH!B');
        Cell('0o', 'oU', '', true, 'ip0-H-H-oip+H+U+oip+.');
        Cell('0o', 'Uo', 'H', false, 'ip0HHUHwoo.');
        Cell('0o', 'Uo', '', true, 'ip0-H-H-U-H-oip+oip+.');
        Cell('0o', 'UU', 'H', false, 'ip0HHUHwUo.');
        Cell('0o', 'UU', '', true, 'ip0-H-H-U-H-U-oip+.');
        Cell('Q', 'o', 'H', false, 'ipHH!B');
        Cell('Q', 'o', '', true, 'ipH+H+oip+Qip+.');
        Cell('Q', 'U', 'H', false, 'ipHH!B');
        Cell('Q', 'U', '', true, 'ipH+H+U+Qip+.');
        Cell('Q', 'Xo', 'H', false, 'ipHHXH!B');
        Cell('Q', 'Xo', '', true, 'ipH+H-X-H-oip+Qip+.');
        Cell('Q', 'XU', 'H', false, 'ipHHXH!B');
        Cell('Q', 'XU', '', true, 'ipH+H-X-H-U-Qip+.');
        Cell('Q', 'Wo', 'H', false, 'ipHHWH!B');
        Cell('Q', 'Wo', '', true, 'ipH+H-W-H-oip+Qip+.');
        Cell('Q', 'WU', 'H', false, 'ipHHWH!B');
        Cell('Q', 'WU', '', true, 'ipH+H-W-H-U-Qip+.');
        Cell('Q', 'So', 'H', false, 'ipHrSH!B');
        Cell('Q', 'So', '', true, 'ipH+rS+H+oip+Qip+.');
        Cell('Q', 'SU', 'H', false, 'ipHrSH!B');
        Cell('Q', 'SU', '', true, 'ipH+rS+H+U+Qip+.');
        Cell('Q', 'qo', 'H', false, 'ipHHqH!B');
        Cell('Q', 'qo', '', true, 'ipH+H+q+H+oip+Qip+.');
        Cell('Q', 'qU', 'H', false, 'ipHHqH!B');
        Cell('Q', 'qU', '', true, 'ipH+H+q+H+U+Qip+.');
        Cell('Q', 'oo', 'H', false, 'ipHHoipH!B');
        Cell('Q', 'oo', '', true, 'ipH+H+oip+H+oip+Qip+.');
        Cell('Q', 'oU', 'H', false, 'ipHHoipH!B');
        Cell('Q', 'oU', '', true, 'ipH+H+oip+H+U+Qip+.');
        Cell('Q', 'Uo', 'H', false, 'ipHHUH!B');
        Cell('Q', 'Uo', '', true, 'ipH+H+U+H+oip+Qip+.');
        Cell('Q', 'UU', 'H', false, 'ipHHUH!B');
        Cell('Q', 'UU', '', true, 'ipH+H+U+H+U+Qip+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Entry_6()
    begin
        Cell('q', 'o', 'H', false, 'ipHH!B');
        Cell('q', 'o', '', true, 'ipH+H+oip+q+.');
        Cell('q', 'U', 'H', false, 'ipHH!B');
        Cell('q', 'U', '', true, 'ipH+H+U+q+.');
        Cell('q', 'Xo', 'H', false, 'ipHHXH!B');
        Cell('q', 'Xo', '', true, 'ipH+H-X-H-oip+q-.');
        Cell('q', 'XU', 'H', false, 'ipHHXH!B');
        Cell('q', 'XU', '', true, 'ipH+H-X-H-U-q-.');
        Cell('q', 'Wo', 'H', false, 'ipHHWH!B');
        Cell('q', 'Wo', '', true, 'ipH+H-W-H-oip+q-.');
        Cell('q', 'WU', 'H', false, 'ipHHWH!B');
        Cell('q', 'WU', '', true, 'ipH+H-W-H-U-q-.');
        Cell('q', 'So', 'H', false, 'ipHrSH!B');
        Cell('q', 'So', '', true, 'ipH+rS+H+oip+q+.');
        Cell('q', 'SU', 'H', false, 'ipHrSH!B');
        Cell('q', 'SU', '', true, 'ipH+rS+H+U+q+.');
        Cell('q', 'qo', 'H', false, 'ipHHqH!B');
        Cell('q', 'qo', '', true, 'ipH+H+q+H+oip+q+.');
        Cell('q', 'qU', 'H', false, 'ipHHqH!B');
        Cell('q', 'qU', '', true, 'ipH+H+q+H+U+q+.');
        Cell('q', 'oo', 'H', false, 'ipHHoipH!B');
        Cell('q', 'oo', '', true, 'ipH+H+oip+H+oip+q+.');
        Cell('q', 'oU', 'H', false, 'ipHHoipH!B');
        Cell('q', 'oU', '', true, 'ipH+H+oip+H+U+q+.');
        Cell('q', 'Uo', 'H', false, 'ipHHUH!B');
        Cell('q', 'Uo', '', true, 'ipH+H+U+H+oip+q+.');
        Cell('q', 'UU', 'H', false, 'ipHHUH!B');
        Cell('q', 'UU', '', true, 'ipH+H+U+H+U+q+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Back_1()
    begin
        Cell('Uo', 'S', 'T', false, 'ipHrSUH!B');
        Cell('Uo', 'S', '', true, 'ipH+rS+U+H+oip+.');
        Cell('UU', 'S', 'T', false, 'ipHrSUH!B');
        Cell('UU', 'S', '', true, 'ipH+rS+U+H+U+.');
        Cell('UX', 'S', 'T', false, 'ipHrSUHwX.');
        Cell('UX', 'S', '', true, 'ipH+rS+U+H-X-.');
        Cell('US', 'S', 'T', false, 'ipHrSU!R');
        Cell('US', 'S', '', true, 'ipH+rS+U+!R+');
        Cell('Uq', 'S', 'T', false, 'ipHrSUH!B');
        Cell('Uq', 'S', '', true, 'ipH+rS+U+H+q+.');
        Cell('Uo', 'X', 'T', false, 'ipHHXUHwo.');
        Cell('Uo', 'X', '', true, 'ipH+H-X-U-H-oip+.');
        Cell('UU', 'X', 'T', false, 'ipHHXUHwU.');
        Cell('UU', 'X', '', true, 'ipH+H-X-U-H-U-.');
        Cell('UX', 'X', 'T', false, 'ipHHXUHwX.');
        Cell('UX', 'X', '', true, 'ipH+H-X-U-H-X-.');
        Cell('US', 'X', 'T', false, 'ipHHXUrS.');
        Cell('US', 'X', '', true, 'ipH+H-X-U-rS-.');
        Cell('Uq', 'X', 'T', false, 'ipHHXUH!B');
        Cell('Uq', 'X', '', true, 'ipH+H-X-U-H+q+.');
        Cell('Uo', 'W', 'T', false, 'ipHHWUHwo.');
        Cell('Uo', 'W', '', true, 'ipH+H-W-U-H-oip+.');
        Cell('UU', 'W', 'T', false, 'ipHHWUHwU.');
        Cell('UU', 'W', '', true, 'ipH+H-W-U-H-U-.');
        Cell('UX', 'W', 'T', false, 'ipHHWUHwX.');
        Cell('UX', 'W', '', true, 'ipH+H-W-U-H-X-.');
        Cell('US', 'W', 'T', false, 'ipHHWUrS.');
        Cell('US', 'W', '', true, 'ipH+H-W-U-rS-.');
        Cell('Uq', 'W', 'T', false, 'ipHHWUH!B');
        Cell('Uq', 'W', '', true, 'ipH+H-W-U-H+q+.');
        Cell('Uo', 'U', 'T', false, 'ipHHUUH!B');
        Cell('Uo', 'U', '', true, 'ipH+H+U+U+H+oip+.');
        Cell('UU', 'U', 'T', false, 'ipHHUUH!B');
        Cell('UU', 'U', '', true, 'ipH+H+U+U+H+U+.');
        Cell('UX', 'U', 'T', false, 'ipHHUUHwX.');
        Cell('UX', 'U', '', true, 'ipH+H+U+U+H-X-.');
        Cell('US', 'U', 'T', false, 'ipHHUUrS.');
        Cell('US', 'U', '', true, 'ipH+H+U+U+rS+.');
        Cell('Uq', 'U', 'T', false, 'ipHHUUH!B');
        Cell('Uq', 'U', '', true, 'ipH+H+U+U+H+q+.');
        Cell('Uo', 'o', 'T', false, 'ipHHoUH!B');
        Cell('Uo', 'o', '', true, 'ipH+H+oip+U+H+oip+.');
        Cell('UU', 'o', 'T', false, 'ipHHoUH!B');
        Cell('UU', 'o', '', true, 'ipH+H+oip+U+H+U+.');
        Cell('UX', 'o', 'T', false, 'ipHHoUHwX.');
        Cell('UX', 'o', '', true, 'ipH+H+oip+U+H-X-.');
        Cell('US', 'o', 'T', false, 'ipHHoUrS.');
        Cell('US', 'o', '', true, 'ipH+H+oip+U+rS+.');
        Cell('Uq', 'o', 'T', false, 'ipHHoUH!B');
        Cell('Uq', 'o', '', true, 'ipH+H+oip+U+H+q+.');
        Cell('Uo', 'q', 'T', false, 'ipHHqUH!B');
        Cell('Uo', 'q', '', true, 'ipH+H+q+U+H+oip+.');
        Cell('UU', 'q', 'T', false, 'ipHHqUH!B');
        Cell('UU', 'q', '', true, 'ipH+H+q+U+H+U+.');
        Cell('UX', 'q', 'T', false, 'ipHHqUHwX.');
        Cell('UX', 'q', '', true, 'ipH+H+q+U+H-X-.');
        Cell('US', 'q', 'T', false, 'ipHHqUrS.');
        Cell('US', 'q', '', true, 'ipH+H+q+U+rS+.');
        Cell('Uq', 'q', 'T', false, 'ipHHqUH!B');
        Cell('Uq', 'q', '', true, 'ipH+H+q+U+H+q+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Back_2()
    begin
        Cell('Uo', 'C', 'T', false, 'ipHCUH!B');
        Cell('Uo', 'C', '', true, 'ipH+Cip+U+H+oip+.');
        Cell('UU', 'C', 'T', false, 'ipHCUH!B');
        Cell('UU', 'C', '', true, 'ipH+Cip+U+H+U+.');
        Cell('UX', 'C', 'T', false, 'ipHCUHwX.');
        Cell('UX', 'C', '', true, 'ipH+Cip+U+H-X-.');
        Cell('US', 'C', 'T', false, 'ipHCUrS.');
        Cell('US', 'C', '', true, 'ipH+Cip+U+rS+.');
        Cell('Uq', 'C', 'T', false, 'ipHCUH!B');
        Cell('Uq', 'C', '', true, 'ipH+Cip+U+H+q+.');
        Cell('Uo', '1', 'T', false, 'ipH1UH!B');
        Cell('Uo', '1', '', true, 'ipH+1+U+H+oip+.');
        Cell('UU', '1', 'T', false, 'ipH1UH!B');
        Cell('UU', '1', '', true, 'ipH+1+U+H+U+.');
        Cell('UX', '1', 'T', false, 'ipH1UHwX.');
        Cell('UX', '1', '', true, 'ipH+1+U+H-X-.');
        Cell('US', '1', 'T', false, 'ipH1UrS.');
        Cell('US', '1', '', true, 'ipH+1+U+rS+.');
        Cell('Uq', '1', 'T', false, 'ipH1UH!B');
        Cell('Uq', '1', '', true, 'ipH+1+U+H+q+.');
        Cell('Uo', '0', 'T', false, 'ipH0UHwo.');
        Cell('Uo', '0', '', true, 'ipH+0-U-H-oip+.');
        Cell('UU', '0', 'T', false, 'ipH0UHwU.');
        Cell('UU', '0', '', true, 'ipH+0-U-H-U-.');
        Cell('UX', '0', 'T', false, 'ipH0UHwX.');
        Cell('UX', '0', '', true, 'ipH+0-U-H-X-.');
        Cell('US', '0', 'T', false, 'ipH0UrS.');
        Cell('US', '0', '', true, 'ipH+0-U-rS-.');
        Cell('Uq', '0', 'T', false, 'ipH0UH!B');
        Cell('Uq', '0', '', true, 'ipH+0-U-H+q+.');
        Cell('oo', 'S', 'T', false, 'ipHrSoipH!B');
        Cell('oo', 'S', '', true, 'ipH+rS+oip+H+oip+.');
        Cell('oU', 'S', 'T', false, 'ipHrSoipH!B');
        Cell('oU', 'S', '', true, 'ipH+rS+oip+H+U+.');
        Cell('oX', 'S', 'T', false, 'ipHrSoipHwX.');
        Cell('oX', 'S', '', true, 'ipH+rS+oip+H-X-.');
        Cell('oS', 'S', 'T', false, 'ipHrSoiprS.');
        Cell('oS', 'S', '', true, 'ipH+rS+oip+rS+.');
        Cell('oq', 'S', 'T', false, 'ipHrSoipH!B');
        Cell('oq', 'S', '', true, 'ipH+rS+oip+H+q+.');
        Cell('oo', 'X', 'T', false, 'ipHHXoipH!B');
        Cell('oo', 'X', '', true, 'ipH+H-X-oip+H+oip+.');
        Cell('oU', 'X', 'T', false, 'ipHHXoipH!B');
        Cell('oU', 'X', '', true, 'ipH+H-X-oip+H+U+.');
        Cell('oX', 'X', 'T', false, 'ipHHXoipHwX.');
        Cell('oX', 'X', '', true, 'ipH+H-X-oip+H-X-.');
        Cell('oS', 'X', 'T', false, 'ipHHXoiprS.');
        Cell('oS', 'X', '', true, 'ipH+H-X-oip+rS+.');
        Cell('oq', 'X', 'T', false, 'ipHHXoipH!B');
        Cell('oq', 'X', '', true, 'ipH+H-X-oip+H+q+.');
        Cell('oo', 'W', 'T', false, 'ipHHWoipH!B');
        Cell('oo', 'W', '', true, 'ipH+H-W-oip+H+oip+.');
        Cell('oU', 'W', 'T', false, 'ipHHWoipH!B');
        Cell('oU', 'W', '', true, 'ipH+H-W-oip+H+U+.');
        Cell('oX', 'W', 'T', false, 'ipHHWoipHwX.');
        Cell('oX', 'W', '', true, 'ipH+H-W-oip+H-X-.');
        Cell('oS', 'W', 'T', false, 'ipHHWoiprS.');
        Cell('oS', 'W', '', true, 'ipH+H-W-oip+rS+.');
        Cell('oq', 'W', 'T', false, 'ipHHWoipH!B');
        Cell('oq', 'W', '', true, 'ipH+H-W-oip+H+q+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Back_3()
    begin
        Cell('oo', 'U', 'T', false, 'ipHHUoipH!B');
        Cell('oo', 'U', '', true, 'ipH+H+U+oip+H+oip+.');
        Cell('oU', 'U', 'T', false, 'ipHHUoipH!B');
        Cell('oU', 'U', '', true, 'ipH+H+U+oip+H+U+.');
        Cell('oX', 'U', 'T', false, 'ipHHUoipHwX.');
        Cell('oX', 'U', '', true, 'ipH+H+U+oip+H-X-.');
        Cell('oS', 'U', 'T', false, 'ipHHUoiprS.');
        Cell('oS', 'U', '', true, 'ipH+H+U+oip+rS+.');
        Cell('oq', 'U', 'T', false, 'ipHHUoipH!B');
        Cell('oq', 'U', '', true, 'ipH+H+U+oip+H+q+.');
        Cell('oo', 'o', 'T', false, 'ipHHooipH!B');
        Cell('oo', 'o', '', true, 'ipH+H+oip+oip+H+oip+.');
        Cell('oU', 'o', 'T', false, 'ipHHooipH!B');
        Cell('oU', 'o', '', true, 'ipH+H+oip+oip+H+U+.');
        Cell('oX', 'o', 'T', false, 'ipHHooipHwX.');
        Cell('oX', 'o', '', true, 'ipH+H+oip+oip+H-X-.');
        Cell('oS', 'o', 'T', false, 'ipHHooiprS.');
        Cell('oS', 'o', '', true, 'ipH+H+oip+oip+rS+.');
        Cell('oq', 'o', 'T', false, 'ipHHooipH!B');
        Cell('oq', 'o', '', true, 'ipH+H+oip+oip+H+q+.');
        Cell('oo', 'q', 'T', false, 'ipHHqoipH!B');
        Cell('oo', 'q', '', true, 'ipH+H+q+oip+H+oip+.');
        Cell('oU', 'q', 'T', false, 'ipHHqoipH!B');
        Cell('oU', 'q', '', true, 'ipH+H+q+oip+H+U+.');
        Cell('oX', 'q', 'T', false, 'ipHHqoipHwX.');
        Cell('oX', 'q', '', true, 'ipH+H+q+oip+H-X-.');
        Cell('oS', 'q', 'T', false, 'ipHHqoiprS.');
        Cell('oS', 'q', '', true, 'ipH+H+q+oip+rS+.');
        Cell('oq', 'q', 'T', false, 'ipHHqoipH!B');
        Cell('oq', 'q', '', true, 'ipH+H+q+oip+H+q+.');
        Cell('oo', 'C', 'T', false, 'ipHCoipH!B');
        Cell('oo', 'C', '', true, 'ipH+Cip+oip+H+oip+.');
        Cell('oU', 'C', 'T', false, 'ipHCoipH!B');
        Cell('oU', 'C', '', true, 'ipH+Cip+oip+H+U+.');
        Cell('oX', 'C', 'T', false, 'ipHCoipHwX.');
        Cell('oX', 'C', '', true, 'ipH+Cip+oip+H-X-.');
        Cell('oS', 'C', 'T', false, 'ipHCoiprS.');
        Cell('oS', 'C', '', true, 'ipH+Cip+oip+rS+.');
        Cell('oq', 'C', 'T', false, 'ipHCoipH!B');
        Cell('oq', 'C', '', true, 'ipH+Cip+oip+H+q+.');
        Cell('oo', '1', 'T', false, 'ipH1oipH!B');
        Cell('oo', '1', '', true, 'ipH+1+oip+H+oip+.');
        Cell('oU', '1', 'T', false, 'ipH1oipH!B');
        Cell('oU', '1', '', true, 'ipH+1+oip+H+U+.');
        Cell('oX', '1', 'T', false, 'ipH1oipHwX.');
        Cell('oX', '1', '', true, 'ipH+1+oip+H-X-.');
        Cell('oS', '1', 'T', false, 'ipH1oiprS.');
        Cell('oS', '1', '', true, 'ipH+1+oip+rS+.');
        Cell('oq', '1', 'T', false, 'ipH1oipH!B');
        Cell('oq', '1', '', true, 'ipH+1+oip+H+q+.');
        Cell('oo', '0', 'T', false, 'ipH0oipH!B');
        Cell('oo', '0', '', true, 'ipH+0-oip+H+oip+.');
        Cell('oU', '0', 'T', false, 'ipH0oipH!B');
        Cell('oU', '0', '', true, 'ipH+0-oip+H+U+.');
        Cell('oX', '0', 'T', false, 'ipH0oipHwX.');
        Cell('oX', '0', '', true, 'ipH+0-oip+H-X-.');
        Cell('oS', '0', 'T', false, 'ipH0oiprS.');
        Cell('oS', '0', '', true, 'ipH+0-oip+rS+.');
        Cell('oq', '0', 'T', false, 'ipH0oipH!B');
        Cell('oq', '0', '', true, 'ipH+0-oip+H+q+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Back_4()
    begin
        Cell('qo', 'S', 'T', false, 'ipHrSqH!B');
        Cell('qo', 'S', '', true, 'ipH+rS+q+H+oip+.');
        Cell('qU', 'S', 'T', false, 'ipHrSqH!B');
        Cell('qU', 'S', '', true, 'ipH+rS+q+H+U+.');
        Cell('qX', 'S', 'T', false, 'ipHrSqHwX.');
        Cell('qX', 'S', '', true, 'ipH+rS+q+H-X-.');
        Cell('qS', 'S', 'T', false, 'ipHrSq!R');
        Cell('qS', 'S', '', true, 'ipH+rS+q+!R+');
        Cell('qq', 'S', 'T', false, 'ipHrSqH!B');
        Cell('qq', 'S', '', true, 'ipH+rS+q+H+q+.');
        Cell('qo', 'X', 'T', false, 'ipHHXqHwo.');
        Cell('qo', 'X', '', true, 'ipH+H-X-q-H-oip+.');
        Cell('qU', 'X', 'T', false, 'ipHHXqHwU.');
        Cell('qU', 'X', '', true, 'ipH+H-X-q-H-U-.');
        Cell('qX', 'X', 'T', false, 'ipHHXqHwX.');
        Cell('qX', 'X', '', true, 'ipH+H-X-q-H-X-.');
        Cell('qS', 'X', 'T', false, 'ipHHXqrS.');
        Cell('qS', 'X', '', true, 'ipH+H-X-q-rS-.');
        Cell('qq', 'X', 'T', false, 'ipHHXqH!B');
        Cell('qq', 'X', '', true, 'ipH+H-X-q-H+q+.');
        Cell('qo', 'W', 'T', false, 'ipHHWqHwo.');
        Cell('qo', 'W', '', true, 'ipH+H-W-q-H-oip+.');
        Cell('qU', 'W', 'T', false, 'ipHHWqHwU.');
        Cell('qU', 'W', '', true, 'ipH+H-W-q-H-U-.');
        Cell('qX', 'W', 'T', false, 'ipHHWqHwX.');
        Cell('qX', 'W', '', true, 'ipH+H-W-q-H-X-.');
        Cell('qS', 'W', 'T', false, 'ipHHWqrS.');
        Cell('qS', 'W', '', true, 'ipH+H-W-q-rS-.');
        Cell('qq', 'W', 'T', false, 'ipHHWqH!B');
        Cell('qq', 'W', '', true, 'ipH+H-W-q-H+q+.');
        Cell('qo', 'U', 'T', false, 'ipHHUqH!B');
        Cell('qo', 'U', '', true, 'ipH+H+U+q+H+oip+.');
        Cell('qU', 'U', 'T', false, 'ipHHUqH!B');
        Cell('qU', 'U', '', true, 'ipH+H+U+q+H+U+.');
        Cell('qX', 'U', 'T', false, 'ipHHUqHwX.');
        Cell('qX', 'U', '', true, 'ipH+H+U+q+H-X-.');
        Cell('qS', 'U', 'T', false, 'ipHHUqrS.');
        Cell('qS', 'U', '', true, 'ipH+H+U+q+rS+.');
        Cell('qq', 'U', 'T', false, 'ipHHUqH!B');
        Cell('qq', 'U', '', true, 'ipH+H+U+q+H+q+.');
        Cell('qo', 'o', 'T', false, 'ipHHoqH!B');
        Cell('qo', 'o', '', true, 'ipH+H+oip+q+H+oip+.');
        Cell('qU', 'o', 'T', false, 'ipHHoqH!B');
        Cell('qU', 'o', '', true, 'ipH+H+oip+q+H+U+.');
        Cell('qX', 'o', 'T', false, 'ipHHoqHwX.');
        Cell('qX', 'o', '', true, 'ipH+H+oip+q+H-X-.');
        Cell('qS', 'o', 'T', false, 'ipHHoqrS.');
        Cell('qS', 'o', '', true, 'ipH+H+oip+q+rS+.');
        Cell('qq', 'o', 'T', false, 'ipHHoqH!B');
        Cell('qq', 'o', '', true, 'ipH+H+oip+q+H+q+.');
        Cell('qo', 'q', 'T', false, 'ipHHqqH!B');
        Cell('qo', 'q', '', true, 'ipH+H+q+q+H+oip+.');
        Cell('qU', 'q', 'T', false, 'ipHHqqH!B');
        Cell('qU', 'q', '', true, 'ipH+H+q+q+H+U+.');
        Cell('qX', 'q', 'T', false, 'ipHHqqHwX.');
        Cell('qX', 'q', '', true, 'ipH+H+q+q+H-X-.');
        Cell('qS', 'q', 'T', false, 'ipHHqqrS.');
        Cell('qS', 'q', '', true, 'ipH+H+q+q+rS+.');
        Cell('qq', 'q', 'T', false, 'ipHHqqH!B');
        Cell('qq', 'q', '', true, 'ipH+H+q+q+H+q+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Back_5()
    begin
        Cell('qo', 'C', 'T', false, 'ipHCqH!B');
        Cell('qo', 'C', '', true, 'ipH+Cip+q+H+oip+.');
        Cell('qU', 'C', 'T', false, 'ipHCqH!B');
        Cell('qU', 'C', '', true, 'ipH+Cip+q+H+U+.');
        Cell('qX', 'C', 'T', false, 'ipHCqHwX.');
        Cell('qX', 'C', '', true, 'ipH+Cip+q+H-X-.');
        Cell('qS', 'C', 'T', false, 'ipHCqrS.');
        Cell('qS', 'C', '', true, 'ipH+Cip+q+rS+.');
        Cell('qq', 'C', 'T', false, 'ipHCqH!B');
        Cell('qq', 'C', '', true, 'ipH+Cip+q+H+q+.');
        Cell('qo', '1', 'T', false, 'ipH1qH!B');
        Cell('qo', '1', '', true, 'ipH+1+q+H+oip+.');
        Cell('qU', '1', 'T', false, 'ipH1qH!B');
        Cell('qU', '1', '', true, 'ipH+1+q+H+U+.');
        Cell('qX', '1', 'T', false, 'ipH1qHwX.');
        Cell('qX', '1', '', true, 'ipH+1+q+H-X-.');
        Cell('qS', '1', 'T', false, 'ipH1qrS.');
        Cell('qS', '1', '', true, 'ipH+1+q+rS+.');
        Cell('qq', '1', 'T', false, 'ipH1qH!B');
        Cell('qq', '1', '', true, 'ipH+1+q+H+q+.');
        Cell('qo', '0', 'T', false, 'ipH0qHwo.');
        Cell('qo', '0', '', true, 'ipH+0-q-H-oip+.');
        Cell('qU', '0', 'T', false, 'ipH0qHwU.');
        Cell('qU', '0', '', true, 'ipH+0-q-H-U-.');
        Cell('qX', '0', 'T', false, 'ipH0qHwX.');
        Cell('qX', '0', '', true, 'ipH+0-q-H-X-.');
        Cell('qS', '0', 'T', false, 'ipH0qrS.');
        Cell('qS', '0', '', true, 'ipH+0-q-rS-.');
        Cell('qq', '0', 'T', false, 'ipH0qH!B');
        Cell('qq', '0', '', true, 'ipH+0-q-H+q+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Mixed_1()
    begin
        Cell('n', '1>o', 'H', false, 'ipH1ipH!B');
        Cell('n', '1>o', '', true, 'ipH+1+ipH+oip+nip+.');
        Cell('n', '1>U', 'H', false, 'ipH1ipH!B');
        Cell('n', '1>U', '', true, 'ipH+1+ipH+U+nip+.');
        Cell('n', '1>X', 'H', false, 'ipH1ipH!B');
        Cell('n', '1>X', '', true, 'ipH+1+ipH-X-nip+.');
        Cell('n', '1>W', 'H', false, 'ipH1ipH!B');
        Cell('n', '1>W', '', true, 'ipH+1+ipH-W-nip+.');
        Cell('n', '1>S', 'H', false, 'ipH1iprSn.');
        Cell('n', '1>S', '', true, 'ipH+1+iprS+nip+.');
        Cell('n', '1>s', 'H', false, 'ipH1ipr+sn.');
        Cell('n', '1>s', '', true, 'ipH+1+ipr+s+nip+.');
        Cell('n', '1>q', 'H', false, 'ipH1ipH!B');
        Cell('n', '1>q', '', true, 'ipH+1+ipH+q+nip+.');
        Cell('n', '0>o', 'H', false, 'ipH0ipH!B');
        Cell('n', '0>o', '', true, 'ipH+0-ipH+oip+nip+.');
        Cell('n', '0>U', 'H', false, 'ipH0ipH!B');
        Cell('n', '0>U', '', true, 'ipH+0-ipH+U+nip+.');
        Cell('n', '0>X', 'H', false, 'ipH0ipH!B');
        Cell('n', '0>X', '', true, 'ipH+0-ipH-X-nip+.');
        Cell('n', '0>W', 'H', false, 'ipH0ipH!B');
        Cell('n', '0>W', '', true, 'ipH+0-ipH-W-nip+.');
        Cell('n', '0>S', 'H', false, 'ipH0iprSn.');
        Cell('n', '0>S', '', true, 'ipH+0-iprS+nip+.');
        Cell('n', '0>s', 'H', false, 'ipH0ipr+sn.');
        Cell('n', '0>s', '', true, 'ipH+0-ipr+s+nip+.');
        Cell('n', '0>q', 'H', false, 'ipH0ipH!B');
        Cell('n', '0>q', '', true, 'ipH+0-ipH+q+nip+.');
        Cell('n', 'X>o', 'H', false, 'ipHHXipH!B');
        Cell('n', 'X>o', '', true, 'ipH+H-X-ipH+oip+nip+.');
        Cell('n', 'X>U', 'H', false, 'ipHHXipH!B');
        Cell('n', 'X>U', '', true, 'ipH+H-X-ipH+U+nip+.');
        Cell('n', 'X>X', 'H', false, 'ipHHXipH!B');
        Cell('n', 'X>X', '', true, 'ipH+H-X-ipH-X-nip+.');
        Cell('n', 'X>W', 'H', false, 'ipHHXipH!B');
        Cell('n', 'X>W', '', true, 'ipH+H-X-ipH-W-nip+.');
        Cell('n', 'X>S', 'H', false, 'ipHHXiprSn.');
        Cell('n', 'X>S', '', true, 'ipH+H-X-iprS+nip+.');
        Cell('n', 'X>s', 'H', false, 'ipHHXipr+sn.');
        Cell('n', 'X>s', '', true, 'ipH+H-X-ipr+s+nip+.');
        Cell('n', 'X>q', 'H', false, 'ipHHXipH!B');
        Cell('n', 'X>q', '', true, 'ipH+H-X-ipH+q+nip+.');
        Cell('n', 'W>o', 'H', false, 'ipHHWipH!B');
        Cell('n', 'W>o', '', true, 'ipH+H-W-ipH+oip+nip+.');
        Cell('n', 'W>U', 'H', false, 'ipHHWipH!B');
        Cell('n', 'W>U', '', true, 'ipH+H-W-ipH+U+nip+.');
        Cell('n', 'W>X', 'H', false, 'ipHHWipH!B');
        Cell('n', 'W>X', '', true, 'ipH+H-W-ipH-X-nip+.');
        Cell('n', 'W>W', 'H', false, 'ipHHWipH!B');
        Cell('n', 'W>W', '', true, 'ipH+H-W-ipH-W-nip+.');
        Cell('n', 'W>S', 'H', false, 'ipHHWiprSn.');
        Cell('n', 'W>S', '', true, 'ipH+H-W-iprS+nip+.');
        Cell('n', 'W>s', 'H', false, 'ipHHWipr+sn.');
        Cell('n', 'W>s', '', true, 'ipH+H-W-ipr+s+nip+.');
        Cell('n', 'W>q', 'H', false, 'ipHHWipH!B');
        Cell('n', 'W>q', '', true, 'ipH+H-W-ipH+q+nip+.');
        Cell('n', 'S>o', 'H', false, 'ipHrSipH!B');
        Cell('n', 'S>o', '', true, 'ipH+rS+ipH+oip+nip+.');
        Cell('n', 'S>U', 'H', false, 'ipHrSipH!B');
        Cell('n', 'S>U', '', true, 'ipH+rS+ipH+U+nip+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Mixed_2()
    begin
        Cell('n', 'S>X', 'H', false, 'ipHrSipH!B');
        Cell('n', 'S>X', '', true, 'ipH+rS+ipH-X-nip+.');
        Cell('n', 'S>W', 'H', false, 'ipHrSipH!B');
        Cell('n', 'S>W', '', true, 'ipH+rS+ipH-W-nip+.');
        Cell('n', 'S>S', 'H', false, 'ipHrSiprSn.');
        Cell('n', 'S>S', '', true, 'ipH+rS+iprS+nip+.');
        Cell('n', 'S>s', 'H', false, 'ipHrSipr+sn.');
        Cell('n', 'S>s', '', true, 'ipH+rS+ipr+s+nip+.');
        Cell('n', 'S>q', 'H', false, 'ipHrSipH!B');
        Cell('n', 'S>q', '', true, 'ipH+rS+ipH+q+nip+.');
        Cell('n', 'q>o', 'H', false, 'ipHHqipH!B');
        Cell('n', 'q>o', '', true, 'ipH+H+q+ipH+oip+nip+.');
        Cell('n', 'q>U', 'H', false, 'ipHHqipH!B');
        Cell('n', 'q>U', '', true, 'ipH+H+q+ipH+U+nip+.');
        Cell('n', 'q>X', 'H', false, 'ipHHqipH!B');
        Cell('n', 'q>X', '', true, 'ipH+H+q+ipH-X-nip+.');
        Cell('n', 'q>W', 'H', false, 'ipHHqipH!B');
        Cell('n', 'q>W', '', true, 'ipH+H+q+ipH-W-nip+.');
        Cell('n', 'q>S', 'H', false, 'ipHHqiprSn.');
        Cell('n', 'q>S', '', true, 'ipH+H+q+iprS+nip+.');
        Cell('n', 'q>s', 'H', false, 'ipHHqipr+sn.');
        Cell('n', 'q>s', '', true, 'ipH+H+q+ipr+s+nip+.');
        Cell('n', 'q>q', 'H', false, 'ipHHqipH!B');
        Cell('n', 'q>q', '', true, 'ipH+H+q+ipH+q+nip+.');
        Cell('n', 'o>o', 'H', false, 'ipHHoipH!B');
        Cell('n', 'o>o', '', true, 'ipH+H+oip+ipH+oip+nip+.');
        Cell('n', 'o>U', 'H', false, 'ipHHoipH!B');
        Cell('n', 'o>U', '', true, 'ipH+H+oip+ipH+U+nip+.');
        Cell('n', 'o>X', 'H', false, 'ipHHoipH!B');
        Cell('n', 'o>X', '', true, 'ipH+H+oip+ipH-X-nip+.');
        Cell('n', 'o>W', 'H', false, 'ipHHoipH!B');
        Cell('n', 'o>W', '', true, 'ipH+H+oip+ipH-W-nip+.');
        Cell('n', 'o>S', 'H', false, 'ipHHoiprSn.');
        Cell('n', 'o>S', '', true, 'ipH+H+oip+iprS+nip+.');
        Cell('n', 'o>s', 'H', false, 'ipHHoipr+sn.');
        Cell('n', 'o>s', '', true, 'ipH+H+oip+ipr+s+nip+.');
        Cell('n', 'o>q', 'H', false, 'ipHHoipH!B');
        Cell('n', 'o>q', '', true, 'ipH+H+oip+ipH+q+nip+.');
        Cell('n', 'U>o', 'H', false, 'ipHHUipH!B');
        Cell('n', 'U>o', '', true, 'ipH+H+U+ipH+oip+nip+.');
        Cell('n', 'U>U', 'H', false, 'ipHHUipH!B');
        Cell('n', 'U>U', '', true, 'ipH+H+U+ipH+U+nip+.');
        Cell('n', 'U>X', 'H', false, 'ipHHUipH!B');
        Cell('n', 'U>X', '', true, 'ipH+H+U+ipH-X-nip+.');
        Cell('n', 'U>W', 'H', false, 'ipHHUipH!B');
        Cell('n', 'U>W', '', true, 'ipH+H+U+ipH-W-nip+.');
        Cell('n', 'U>S', 'H', false, 'ipHHUiprSn.');
        Cell('n', 'U>S', '', true, 'ipH+H+U+iprS+nip+.');
        Cell('n', 'U>s', 'H', false, 'ipHHUipr+sn.');
        Cell('n', 'U>s', '', true, 'ipH+H+U+ipr+s+nip+.');
        Cell('n', 'U>q', 'H', false, 'ipHHUipH!B');
        Cell('n', 'U>q', '', true, 'ipH+H+U+ipH+q+nip+.');
        Cell('n', 'C>o', 'H', false, 'ipHCipH!B');
        Cell('n', 'C>o', '', true, 'ipH+Cip+ipH+oip+nip+.');
        Cell('n', 'C>U', 'H', false, 'ipHCipH!B');
        Cell('n', 'C>U', '', true, 'ipH+Cip+ipH+U+nip+.');
        Cell('n', 'C>X', 'H', false, 'ipHCipH!B');
        Cell('n', 'C>X', '', true, 'ipH+Cip+ipH-X-nip+.');
        Cell('n', 'C>W', 'H', false, 'ipHCipH!B');
        Cell('n', 'C>W', '', true, 'ipH+Cip+ipH-W-nip+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Mixed_3()
    begin
        Cell('n', 'C>S', 'H', false, 'ipHCiprSn.');
        Cell('n', 'C>S', '', true, 'ipH+Cip+iprS+nip+.');
        Cell('n', 'C>s', 'H', false, 'ipHCipr+sn.');
        Cell('n', 'C>s', '', true, 'ipH+Cip+ipr+s+nip+.');
        Cell('n', 'C>q', 'H', false, 'ipHCipH!B');
        Cell('n', 'C>q', '', true, 'ipH+Cip+ipH+q+nip+.');
        Cell('n', 'no', 'H', false, 'ipHipHnH!B');
        Cell('n', 'no', '', true, 'ipH+ipH+n+H+oip+nip+.');
        Cell('n', 'nU', 'H', false, 'ipHipHnH!B');
        Cell('n', 'nU', '', true, 'ipH+ipH+n+H+U+nip+.');
        Cell('n', 'nX', 'H', false, 'ipHipHnH!B');
        Cell('n', 'nX', '', true, 'ipH+ipH+n+H-X-nip+.');
        Cell('n', 'nW', 'H', false, 'ipHipHnH!B');
        Cell('n', 'nW', '', true, 'ipH+ipH+n+H-W-nip+.');
        Cell('n', 'nS', 'H', false, 'ipHipHnrSn.');
        Cell('n', 'nS', '', true, 'ipH+ipH+n+rS+nip+.');
        Cell('n', 'ns', 'H', false, 'ipHipHnr+sn.');
        Cell('n', 'ns', '', true, 'ipH+ipH+n+r+s+nip+.');
        Cell('n', 'nq', 'H', false, 'ipHipHnH!B');
        Cell('n', 'nq', '', true, 'ipH+ipH+n+H+q+nip+.');
        Cell('n', 'fo', 'H', false, 'ipHipHfH!B');
        Cell('n', 'fo', '', true, 'ipH+ipH-f+H+oip+nip+.');
        Cell('n', 'fU', 'H', false, 'ipHipHfH!B');
        Cell('n', 'fU', '', true, 'ipH+ipH-f+H+U+nip+.');
        Cell('n', 'fX', 'H', false, 'ipHipHfH!B');
        Cell('n', 'fX', '', true, 'ipH+ipH-f+H-X-nip+.');
        Cell('n', 'fW', 'H', false, 'ipHipHfH!B');
        Cell('n', 'fW', '', true, 'ipH+ipH-f+H-W-nip+.');
        Cell('n', 'fS', 'H', false, 'ipHipHfrSn.');
        Cell('n', 'fS', '', true, 'ipH+ipH-f+rS+nip+.');
        Cell('n', 'fs', 'H', false, 'ipHipHfr+sn.');
        Cell('n', 'fs', '', true, 'ipH+ipH-f+r+s+nip+.');
        Cell('n', 'fq', 'H', false, 'ipHipHfH!B');
        Cell('n', 'fq', '', true, 'ipH+ipH-f+H+q+nip+.');
        Cell('n', 'Qo', 'H', false, 'ipHipHQH!B');
        Cell('n', 'Qo', '', true, 'ipH+ipH+Q+H+oip+nip+.');
        Cell('n', 'QU', 'H', false, 'ipHipHQH!B');
        Cell('n', 'QU', '', true, 'ipH+ipH+Q+H+U+nip+.');
        Cell('n', 'QX', 'H', false, 'ipHipHQH!B');
        Cell('n', 'QX', '', true, 'ipH+ipH+Q+H-X-nip+.');
        Cell('n', 'QW', 'H', false, 'ipHipHQH!B');
        Cell('n', 'QW', '', true, 'ipH+ipH+Q+H-W-nip+.');
        Cell('n', 'QS', 'H', false, 'ipHipHQrSn.');
        Cell('n', 'QS', '', true, 'ipH+ipH+Q+rS+nip+.');
        Cell('n', 'Qs', 'H', false, 'ipHipHQr+sn.');
        Cell('n', 'Qs', '', true, 'ipH+ipH+Q+r+s+nip+.');
        Cell('n', 'Qq', 'H', false, 'ipHipHQH!B');
        Cell('n', 'Qq', '', true, 'ipH+ipH+Q+H+q+nip+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Test3_1()
    begin
        Cell('1Xo', '', '', true, 'ip1+H-X-H-oip+.');
        Cell('1Xo', '', 'T', false, 'ip1HXHwo.');
        Cell('1XU', '', '', true, 'ip1+H-X-H-U-.');
        Cell('1XU', '', 'T', false, 'ip1HXHwU.');
        Cell('1XX', '', '', true, 'ip1+H-X-H-X-.');
        Cell('1XW', '', '', true, 'ip1+H-X-H-W-.');
        Cell('1XS', '', '', true, 'ip1+H-X-rS-.');
        Cell('1Xq', '', '', true, 'ip1+H-X-H+q+.');
        Cell('1Wo', '', '', true, 'ip1+H-W-H-oip+.');
        Cell('1Wo', '', 'T', false, 'ip1HWHwo.');
        Cell('1WU', '', '', true, 'ip1+H-W-H-U-.');
        Cell('1WU', '', 'T', false, 'ip1HWHwU.');
        Cell('1WX', '', '', true, 'ip1+H-W-H-X-.');
        Cell('1WW', '', '', true, 'ip1+H-W-H-W-.');
        Cell('1WS', '', '', true, 'ip1+H-W-rS-.');
        Cell('1Wq', '', '', true, 'ip1+H-W-H+q+.');
        Cell('1So', '', '', true, 'ip1+rS+H+oip+.');
        Cell('1So', '', 'T', false, 'ip1rSH!B');
        Cell('1SU', '', '', true, 'ip1+rS+H+U+.');
        Cell('1SU', '', 'T', false, 'ip1rSH!B');
        Cell('1SX', '', '', true, 'ip1+rS+H-X-.');
        Cell('1SW', '', '', true, 'ip1+rS+H-W-.');
        Cell('1SS', '', '', true, 'ip1+rS+!R+');
        Cell('1Sq', '', '', true, 'ip1+rS+H+q+.');
        Cell('1qo', '', '', true, 'ip1+H+q+H+oip+.');
        Cell('1qo', '', 'T', false, 'ip1HqH!B');
        Cell('1qU', '', '', true, 'ip1+H+q+H+U+.');
        Cell('1qU', '', 'T', false, 'ip1HqH!B');
        Cell('1qX', '', '', true, 'ip1+H+q+H-X-.');
        Cell('1qW', '', '', true, 'ip1+H+q+H-W-.');
        Cell('1qS', '', '', true, 'ip1+H+q+rS+.');
        Cell('1qq', '', '', true, 'ip1+H+q+H+q+.');
        Cell('1oo', '', '', true, 'ip1+H+oip+H+oip+.');
        Cell('1oo', '', 'T', false, 'ip1HoipH!B');
        Cell('1oU', '', '', true, 'ip1+H+oip+H+U+.');
        Cell('1oU', '', 'T', false, 'ip1HoipH!B');
        Cell('1oX', '', '', true, 'ip1+H+oip+H-X-.');
        Cell('1oW', '', '', true, 'ip1+H+oip+H-W-.');
        Cell('1oS', '', '', true, 'ip1+H+oip+rS+.');
        Cell('1oq', '', '', true, 'ip1+H+oip+H+q+.');
        Cell('1Uo', '', '', true, 'ip1+H+U+H+oip+.');
        Cell('1Uo', '', 'T', false, 'ip1HUH!B');
        Cell('1UU', '', '', true, 'ip1+H+U+H+U+.');
        Cell('1UU', '', 'T', false, 'ip1HUH!B');
        Cell('1UX', '', '', true, 'ip1+H+U+H-X-.');
        Cell('1UW', '', '', true, 'ip1+H+U+H-W-.');
        Cell('1US', '', '', true, 'ip1+H+U+rS+.');
        Cell('1Uq', '', '', true, 'ip1+H+U+H+q+.');
        Cell('0Xo', '', '', true, 'ip0-H-X-H-oip+.');
        Cell('0Xo', '', 'T', false, 'ip0HXHwo.');
        Cell('0XU', '', '', true, 'ip0-H-X-H-U-.');
        Cell('0XU', '', 'T', false, 'ip0HXHwU.');
        Cell('0XX', '', '', true, 'ip0-H-X-H-X-.');
        Cell('0XW', '', '', true, 'ip0-H-X-H-W-.');
        Cell('0XS', '', '', true, 'ip0-H-X-rS-.');
        Cell('0Xq', '', '', true, 'ip0-H-X-H+q+.');
        Cell('0Wo', '', '', true, 'ip0-H-W-H-oip+.');
        Cell('0Wo', '', 'T', false, 'ip0HWHwo.');
        Cell('0WU', '', '', true, 'ip0-H-W-H-U-.');
        Cell('0WU', '', 'T', false, 'ip0HWHwU.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Test3_2()
    begin
        Cell('0WX', '', '', true, 'ip0-H-W-H-X-.');
        Cell('0WW', '', '', true, 'ip0-H-W-H-W-.');
        Cell('0WS', '', '', true, 'ip0-H-W-rS-.');
        Cell('0Wq', '', '', true, 'ip0-H-W-H+q+.');
        Cell('0So', '', '', true, 'ip0-rS-H-oip+.');
        Cell('0So', '', 'T', false, 'ip0rSHwo.');
        Cell('0SU', '', '', true, 'ip0-rS-H-U-.');
        Cell('0SU', '', 'T', false, 'ip0rSHwU.');
        Cell('0SX', '', '', true, 'ip0-rS-H-X-.');
        Cell('0SW', '', '', true, 'ip0-rS-H-W-.');
        Cell('0SS', '', '', true, 'ip0-rS-!R-');
        Cell('0Sq', '', '', true, 'ip0-rS-H+q+.');
        Cell('0qo', '', '', true, 'ip0-H+q+H+oip+.');
        Cell('0qo', '', 'T', false, 'ip0HqH!B');
        Cell('0qU', '', '', true, 'ip0-H+q+H+U+.');
        Cell('0qU', '', 'T', false, 'ip0HqH!B');
        Cell('0qX', '', '', true, 'ip0-H+q+H-X-.');
        Cell('0qW', '', '', true, 'ip0-H+q+H-W-.');
        Cell('0qS', '', '', true, 'ip0-H+q+rS+.');
        Cell('0qq', '', '', true, 'ip0-H+q+H+q+.');
        Cell('0oo', '', '', true, 'ip0-H-oip+H+oip+.');
        Cell('0oo', '', 'T', false, 'ip0HoipH!B');
        Cell('0oU', '', '', true, 'ip0-H-oip+H+U+.');
        Cell('0oU', '', 'T', false, 'ip0HoipH!B');
        Cell('0oX', '', '', true, 'ip0-H-oip+H-X-.');
        Cell('0oW', '', '', true, 'ip0-H-oip+H-W-.');
        Cell('0oS', '', '', true, 'ip0-H-oip+rS+.');
        Cell('0oq', '', '', true, 'ip0-H-oip+H+q+.');
        Cell('0Uo', '', '', true, 'ip0-H-U-H-oip+.');
        Cell('0Uo', '', 'T', false, 'ip0HUHwo.');
        Cell('0UU', '', '', true, 'ip0-H-U-H-U-.');
        Cell('0UU', '', 'T', false, 'ip0HUHwU.');
        Cell('0UX', '', '', true, 'ip0-H-U-H-X-.');
        Cell('0UW', '', '', true, 'ip0-H-U-H-W-.');
        Cell('0US', '', '', true, 'ip0-H-U-rS-.');
        Cell('0Uq', '', '', true, 'ip0-H-U-H+q+.');
        Cell('XXo', '', '', true, 'ipH-X-H-X-H-oip+.');
        Cell('XXo', '', 'T', false, 'ipHXHXHwo.');
        Cell('XXU', '', '', true, 'ipH-X-H-X-H-U-.');
        Cell('XXU', '', 'T', false, 'ipHXHXHwU.');
        Cell('XXX', '', '', true, 'ipH-X-H-X-H-X-.');
        Cell('XXW', '', '', true, 'ipH-X-H-X-H-W-.');
        Cell('XXS', '', '', true, 'ipH-X-H-X-rS-.');
        Cell('XXq', '', '', true, 'ipH-X-H-X-H+q+.');
        Cell('XWo', '', '', true, 'ipH-X-H-W-H-oip+.');
        Cell('XWo', '', 'T', false, 'ipHXHWHwo.');
        Cell('XWU', '', '', true, 'ipH-X-H-W-H-U-.');
        Cell('XWU', '', 'T', false, 'ipHXHWHwU.');
        Cell('XWX', '', '', true, 'ipH-X-H-W-H-X-.');
        Cell('XWW', '', '', true, 'ipH-X-H-W-H-W-.');
        Cell('XWS', '', '', true, 'ipH-X-H-W-rS-.');
        Cell('XWq', '', '', true, 'ipH-X-H-W-H+q+.');
        Cell('XSo', '', '', true, 'ipH-X-rS-H-oip+.');
        Cell('XSo', '', 'T', false, 'ipHXrSHwo.');
        Cell('XSU', '', '', true, 'ipH-X-rS-H-U-.');
        Cell('XSU', '', 'T', false, 'ipHXrSHwU.');
        Cell('XSX', '', '', true, 'ipH-X-rS-H-X-.');
        Cell('XSW', '', '', true, 'ipH-X-rS-H-W-.');
        Cell('XSS', '', '', true, 'ipH-X-rS-!R-');
        Cell('XSq', '', '', true, 'ipH-X-rS-H+q+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Test3_3()
    begin
        Cell('Xqo', '', '', true, 'ipH-X-H+q+H+oip+.');
        Cell('Xqo', '', 'T', false, 'ipHXHqH!B');
        Cell('XqU', '', '', true, 'ipH-X-H+q+H+U+.');
        Cell('XqU', '', 'T', false, 'ipHXHqH!B');
        Cell('XqX', '', '', true, 'ipH-X-H+q+H-X-.');
        Cell('XqW', '', '', true, 'ipH-X-H+q+H-W-.');
        Cell('XqS', '', '', true, 'ipH-X-H+q+rS+.');
        Cell('Xqq', '', '', true, 'ipH-X-H+q+H+q+.');
        Cell('Xoo', '', '', true, 'ipH-X-H-oip+H+oip+.');
        Cell('Xoo', '', 'T', false, 'ipHXHoipH!B');
        Cell('XoU', '', '', true, 'ipH-X-H-oip+H+U+.');
        Cell('XoU', '', 'T', false, 'ipHXHoipH!B');
        Cell('XoX', '', '', true, 'ipH-X-H-oip+H-X-.');
        Cell('XoW', '', '', true, 'ipH-X-H-oip+H-W-.');
        Cell('XoS', '', '', true, 'ipH-X-H-oip+rS+.');
        Cell('Xoq', '', '', true, 'ipH-X-H-oip+H+q+.');
        Cell('XUo', '', '', true, 'ipH-X-H-U-H-oip+.');
        Cell('XUo', '', 'T', false, 'ipHXHUHwo.');
        Cell('XUU', '', '', true, 'ipH-X-H-U-H-U-.');
        Cell('XUU', '', 'T', false, 'ipHXHUHwU.');
        Cell('XUX', '', '', true, 'ipH-X-H-U-H-X-.');
        Cell('XUW', '', '', true, 'ipH-X-H-U-H-W-.');
        Cell('XUS', '', '', true, 'ipH-X-H-U-rS-.');
        Cell('XUq', '', '', true, 'ipH-X-H-U-H+q+.');
        Cell('WXo', '', '', true, 'ipH-W-H-X-H-oip+.');
        Cell('WXo', '', 'T', false, 'ipHWHXHwo.');
        Cell('WXU', '', '', true, 'ipH-W-H-X-H-U-.');
        Cell('WXU', '', 'T', false, 'ipHWHXHwU.');
        Cell('WXX', '', '', true, 'ipH-W-H-X-H-X-.');
        Cell('WXW', '', '', true, 'ipH-W-H-X-H-W-.');
        Cell('WXS', '', '', true, 'ipH-W-H-X-rS-.');
        Cell('WXq', '', '', true, 'ipH-W-H-X-H+q+.');
        Cell('WWo', '', '', true, 'ipH-W-H-W-H-oip+.');
        Cell('WWo', '', 'T', false, 'ipHWHWHwo.');
        Cell('WWU', '', '', true, 'ipH-W-H-W-H-U-.');
        Cell('WWU', '', 'T', false, 'ipHWHWHwU.');
        Cell('WWX', '', '', true, 'ipH-W-H-W-H-X-.');
        Cell('WWW', '', '', true, 'ipH-W-H-W-H-W-.');
        Cell('WWS', '', '', true, 'ipH-W-H-W-rS-.');
        Cell('WWq', '', '', true, 'ipH-W-H-W-H+q+.');
        Cell('WSo', '', '', true, 'ipH-W-rS-H-oip+.');
        Cell('WSo', '', 'T', false, 'ipHWrSHwo.');
        Cell('WSU', '', '', true, 'ipH-W-rS-H-U-.');
        Cell('WSU', '', 'T', false, 'ipHWrSHwU.');
        Cell('WSX', '', '', true, 'ipH-W-rS-H-X-.');
        Cell('WSW', '', '', true, 'ipH-W-rS-H-W-.');
        Cell('WSS', '', '', true, 'ipH-W-rS-!R-');
        Cell('WSq', '', '', true, 'ipH-W-rS-H+q+.');
        Cell('Wqo', '', '', true, 'ipH-W-H+q+H+oip+.');
        Cell('Wqo', '', 'T', false, 'ipHWHqH!B');
        Cell('WqU', '', '', true, 'ipH-W-H+q+H+U+.');
        Cell('WqU', '', 'T', false, 'ipHWHqH!B');
        Cell('WqX', '', '', true, 'ipH-W-H+q+H-X-.');
        Cell('WqW', '', '', true, 'ipH-W-H+q+H-W-.');
        Cell('WqS', '', '', true, 'ipH-W-H+q+rS+.');
        Cell('Wqq', '', '', true, 'ipH-W-H+q+H+q+.');
        Cell('Woo', '', '', true, 'ipH-W-H-oip+H+oip+.');
        Cell('Woo', '', 'T', false, 'ipHWHoipH!B');
        Cell('WoU', '', '', true, 'ipH-W-H-oip+H+U+.');
        Cell('WoU', '', 'T', false, 'ipHWHoipH!B');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Test3_4()
    begin
        Cell('WoX', '', '', true, 'ipH-W-H-oip+H-X-.');
        Cell('WoW', '', '', true, 'ipH-W-H-oip+H-W-.');
        Cell('WoS', '', '', true, 'ipH-W-H-oip+rS+.');
        Cell('Woq', '', '', true, 'ipH-W-H-oip+H+q+.');
        Cell('WUo', '', '', true, 'ipH-W-H-U-H-oip+.');
        Cell('WUo', '', 'T', false, 'ipHWHUHwo.');
        Cell('WUU', '', '', true, 'ipH-W-H-U-H-U-.');
        Cell('WUU', '', 'T', false, 'ipHWHUHwU.');
        Cell('WUX', '', '', true, 'ipH-W-H-U-H-X-.');
        Cell('WUW', '', '', true, 'ipH-W-H-U-H-W-.');
        Cell('WUS', '', '', true, 'ipH-W-H-U-rS-.');
        Cell('WUq', '', '', true, 'ipH-W-H-U-H+q+.');
        Cell('SXo', '', '', true, 'iprS+H-X-H-oip+.');
        Cell('SXo', '', 'T', false, 'iprSHXHwo.');
        Cell('SXU', '', '', true, 'iprS+H-X-H-U-.');
        Cell('SXU', '', 'T', false, 'iprSHXHwU.');
        Cell('SXX', '', '', true, 'iprS+H-X-H-X-.');
        Cell('SXW', '', '', true, 'iprS+H-X-H-W-.');
        Cell('SXS', '', '', true, 'iprS+H-X-!R-');
        Cell('SXq', '', '', true, 'iprS+H-X-H+q+.');
        Cell('SWo', '', '', true, 'iprS+H-W-H-oip+.');
        Cell('SWo', '', 'T', false, 'iprSHWHwo.');
        Cell('SWU', '', '', true, 'iprS+H-W-H-U-.');
        Cell('SWU', '', 'T', false, 'iprSHWHwU.');
        Cell('SWX', '', '', true, 'iprS+H-W-H-X-.');
        Cell('SWW', '', '', true, 'iprS+H-W-H-W-.');
        Cell('SWS', '', '', true, 'iprS+H-W-!R-');
        Cell('SWq', '', '', true, 'iprS+H-W-H+q+.');
        Cell('SSo', '', '', true, 'iprS+!R+H+oip+.');
        Cell('SSo', '', 'T', false, 'iprS!RH!B');
        Cell('SSU', '', '', true, 'iprS+!R+H+U+.');
        Cell('SSU', '', 'T', false, 'iprS!RH!B');
        Cell('SSX', '', '', true, 'iprS+!R+H-X-.');
        Cell('SSW', '', '', true, 'iprS+!R+H-W-.');
        Cell('SSS', '', '', true, 'iprS+!R+!R+');
        Cell('SSq', '', '', true, 'iprS+!R+H+q+.');
        Cell('Sqo', '', '', true, 'iprS+H+q+H+oip+.');
        Cell('Sqo', '', 'T', false, 'iprSHqH!B');
        Cell('SqU', '', '', true, 'iprS+H+q+H+U+.');
        Cell('SqU', '', 'T', false, 'iprSHqH!B');
        Cell('SqX', '', '', true, 'iprS+H+q+H-X-.');
        Cell('SqW', '', '', true, 'iprS+H+q+H-W-.');
        Cell('SqS', '', '', true, 'iprS+H+q+!R+');
        Cell('Sqq', '', '', true, 'iprS+H+q+H+q+.');
        Cell('Soo', '', '', true, 'iprS+H+oip+H+oip+.');
        Cell('Soo', '', 'T', false, 'iprSHoipH!B');
        Cell('SoU', '', '', true, 'iprS+H+oip+H+U+.');
        Cell('SoU', '', 'T', false, 'iprSHoipH!B');
        Cell('SoX', '', '', true, 'iprS+H+oip+H-X-.');
        Cell('SoW', '', '', true, 'iprS+H+oip+H-W-.');
        Cell('SoS', '', '', true, 'iprS+H+oip+rS+.');
        Cell('Soq', '', '', true, 'iprS+H+oip+H+q+.');
        Cell('SUo', '', '', true, 'iprS+H+U+H+oip+.');
        Cell('SUo', '', 'T', false, 'iprSHUH!B');
        Cell('SUU', '', '', true, 'iprS+H+U+H+U+.');
        Cell('SUU', '', 'T', false, 'iprSHUH!B');
        Cell('SUX', '', '', true, 'iprS+H+U+H-X-.');
        Cell('SUW', '', '', true, 'iprS+H+U+H-W-.');
        Cell('SUS', '', '', true, 'iprS+H+U+!R+');
        Cell('SUq', '', '', true, 'iprS+H+U+H+q+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Test3_5()
    begin
        Cell('qXo', '', '', true, 'ipH+q+H-X-H-oip+.');
        Cell('qXo', '', 'T', false, 'ipHqHXHwo.');
        Cell('qXU', '', '', true, 'ipH+q+H-X-H-U-.');
        Cell('qXU', '', 'T', false, 'ipHqHXHwU.');
        Cell('qXX', '', '', true, 'ipH+q+H-X-H-X-.');
        Cell('qXW', '', '', true, 'ipH+q+H-X-H-W-.');
        Cell('qXS', '', '', true, 'ipH+q+H-X-rS-.');
        Cell('qXq', '', '', true, 'ipH+q+H-X-H+q+.');
        Cell('qWo', '', '', true, 'ipH+q+H-W-H-oip+.');
        Cell('qWo', '', 'T', false, 'ipHqHWHwo.');
        Cell('qWU', '', '', true, 'ipH+q+H-W-H-U-.');
        Cell('qWU', '', 'T', false, 'ipHqHWHwU.');
        Cell('qWX', '', '', true, 'ipH+q+H-W-H-X-.');
        Cell('qWW', '', '', true, 'ipH+q+H-W-H-W-.');
        Cell('qWS', '', '', true, 'ipH+q+H-W-rS-.');
        Cell('qWq', '', '', true, 'ipH+q+H-W-H+q+.');
        Cell('qSo', '', '', true, 'ipH+q+rS+H+oip+.');
        Cell('qSo', '', 'T', false, 'ipHqrSH!B');
        Cell('qSU', '', '', true, 'ipH+q+rS+H+U+.');
        Cell('qSU', '', 'T', false, 'ipHqrSH!B');
        Cell('qSX', '', '', true, 'ipH+q+rS+H-X-.');
        Cell('qSW', '', '', true, 'ipH+q+rS+H-W-.');
        Cell('qSS', '', '', true, 'ipH+q+rS+!R+');
        Cell('qSq', '', '', true, 'ipH+q+rS+H+q+.');
        Cell('qqo', '', '', true, 'ipH+q+H+q+H+oip+.');
        Cell('qqo', '', 'T', false, 'ipHqHqH!B');
        Cell('qqU', '', '', true, 'ipH+q+H+q+H+U+.');
        Cell('qqU', '', 'T', false, 'ipHqHqH!B');
        Cell('qqX', '', '', true, 'ipH+q+H+q+H-X-.');
        Cell('qqW', '', '', true, 'ipH+q+H+q+H-W-.');
        Cell('qqS', '', '', true, 'ipH+q+H+q+rS+.');
        Cell('qqq', '', '', true, 'ipH+q+H+q+H+q+.');
        Cell('qoo', '', '', true, 'ipH+q+H+oip+H+oip+.');
        Cell('qoo', '', 'T', false, 'ipHqHoipH!B');
        Cell('qoU', '', '', true, 'ipH+q+H+oip+H+U+.');
        Cell('qoU', '', 'T', false, 'ipHqHoipH!B');
        Cell('qoX', '', '', true, 'ipH+q+H+oip+H-X-.');
        Cell('qoW', '', '', true, 'ipH+q+H+oip+H-W-.');
        Cell('qoS', '', '', true, 'ipH+q+H+oip+rS+.');
        Cell('qoq', '', '', true, 'ipH+q+H+oip+H+q+.');
        Cell('qUo', '', '', true, 'ipH+q+H+U+H+oip+.');
        Cell('qUo', '', 'T', false, 'ipHqHUH!B');
        Cell('qUU', '', '', true, 'ipH+q+H+U+H+U+.');
        Cell('qUU', '', 'T', false, 'ipHqHUH!B');
        Cell('qUX', '', '', true, 'ipH+q+H+U+H-X-.');
        Cell('qUW', '', '', true, 'ipH+q+H+U+H-W-.');
        Cell('qUS', '', '', true, 'ipH+q+H+U+rS+.');
        Cell('qUq', '', '', true, 'ipH+q+H+U+H+q+.');
        Cell('oXo', '', '', true, 'ipH+oip+H-X-H-oip+.');
        Cell('oXo', '', 'T', false, 'ipHoipHXHwo.');
        Cell('oXU', '', '', true, 'ipH+oip+H-X-H-U-.');
        Cell('oXU', '', 'T', false, 'ipHoipHXHwU.');
        Cell('oXX', '', '', true, 'ipH+oip+H-X-H-X-.');
        Cell('oXW', '', '', true, 'ipH+oip+H-X-H-W-.');
        Cell('oXS', '', '', true, 'ipH+oip+H-X-rS-.');
        Cell('oXq', '', '', true, 'ipH+oip+H-X-H+q+.');
        Cell('oWo', '', '', true, 'ipH+oip+H-W-H-oip+.');
        Cell('oWo', '', 'T', false, 'ipHoipHWHwo.');
        Cell('oWU', '', '', true, 'ipH+oip+H-W-H-U-.');
        Cell('oWU', '', 'T', false, 'ipHoipHWHwU.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Test3_6()
    begin
        Cell('oWX', '', '', true, 'ipH+oip+H-W-H-X-.');
        Cell('oWW', '', '', true, 'ipH+oip+H-W-H-W-.');
        Cell('oWS', '', '', true, 'ipH+oip+H-W-rS-.');
        Cell('oWq', '', '', true, 'ipH+oip+H-W-H+q+.');
        Cell('oSo', '', '', true, 'ipH+oip+rS+H+oip+.');
        Cell('oSo', '', 'T', false, 'ipHoiprSH!B');
        Cell('oSU', '', '', true, 'ipH+oip+rS+H+U+.');
        Cell('oSU', '', 'T', false, 'ipHoiprSH!B');
        Cell('oSX', '', '', true, 'ipH+oip+rS+H-X-.');
        Cell('oSW', '', '', true, 'ipH+oip+rS+H-W-.');
        Cell('oSS', '', '', true, 'ipH+oip+rS+!R+');
        Cell('oSq', '', '', true, 'ipH+oip+rS+H+q+.');
        Cell('oqo', '', '', true, 'ipH+oip+H+q+H+oip+.');
        Cell('oqo', '', 'T', false, 'ipHoipHqH!B');
        Cell('oqU', '', '', true, 'ipH+oip+H+q+H+U+.');
        Cell('oqU', '', 'T', false, 'ipHoipHqH!B');
        Cell('oqX', '', '', true, 'ipH+oip+H+q+H-X-.');
        Cell('oqW', '', '', true, 'ipH+oip+H+q+H-W-.');
        Cell('oqS', '', '', true, 'ipH+oip+H+q+rS+.');
        Cell('oqq', '', '', true, 'ipH+oip+H+q+H+q+.');
        Cell('ooo', '', '', true, 'ipH+oip+H+oip+H+oip+.');
        Cell('ooo', '', 'T', false, 'ipHoipHoipH!B');
        Cell('ooU', '', '', true, 'ipH+oip+H+oip+H+U+.');
        Cell('ooU', '', 'T', false, 'ipHoipHoipH!B');
        Cell('ooX', '', '', true, 'ipH+oip+H+oip+H-X-.');
        Cell('ooW', '', '', true, 'ipH+oip+H+oip+H-W-.');
        Cell('ooS', '', '', true, 'ipH+oip+H+oip+rS+.');
        Cell('ooq', '', '', true, 'ipH+oip+H+oip+H+q+.');
        Cell('oUo', '', '', true, 'ipH+oip+H+U+H+oip+.');
        Cell('oUo', '', 'T', false, 'ipHoipHUH!B');
        Cell('oUU', '', '', true, 'ipH+oip+H+U+H+U+.');
        Cell('oUU', '', 'T', false, 'ipHoipHUH!B');
        Cell('oUX', '', '', true, 'ipH+oip+H+U+H-X-.');
        Cell('oUW', '', '', true, 'ipH+oip+H+U+H-W-.');
        Cell('oUS', '', '', true, 'ipH+oip+H+U+rS+.');
        Cell('oUq', '', '', true, 'ipH+oip+H+U+H+q+.');
        Cell('UXo', '', '', true, 'ipH+U+H-X-H-oip+.');
        Cell('UXo', '', 'T', false, 'ipHUHXHwo.');
        Cell('UXU', '', '', true, 'ipH+U+H-X-H-U-.');
        Cell('UXU', '', 'T', false, 'ipHUHXHwU.');
        Cell('UXX', '', '', true, 'ipH+U+H-X-H-X-.');
        Cell('UXW', '', '', true, 'ipH+U+H-X-H-W-.');
        Cell('UXS', '', '', true, 'ipH+U+H-X-rS-.');
        Cell('UXq', '', '', true, 'ipH+U+H-X-H+q+.');
        Cell('UWo', '', '', true, 'ipH+U+H-W-H-oip+.');
        Cell('UWo', '', 'T', false, 'ipHUHWHwo.');
        Cell('UWU', '', '', true, 'ipH+U+H-W-H-U-.');
        Cell('UWU', '', 'T', false, 'ipHUHWHwU.');
        Cell('UWX', '', '', true, 'ipH+U+H-W-H-X-.');
        Cell('UWW', '', '', true, 'ipH+U+H-W-H-W-.');
        Cell('UWS', '', '', true, 'ipH+U+H-W-rS-.');
        Cell('UWq', '', '', true, 'ipH+U+H-W-H+q+.');
        Cell('USo', '', '', true, 'ipH+U+rS+H+oip+.');
        Cell('USo', '', 'T', false, 'ipHUrSH!B');
        Cell('USU', '', '', true, 'ipH+U+rS+H+U+.');
        Cell('USU', '', 'T', false, 'ipHUrSH!B');
        Cell('USX', '', '', true, 'ipH+U+rS+H-X-.');
        Cell('USW', '', '', true, 'ipH+U+rS+H-W-.');
        Cell('USS', '', '', true, 'ipH+U+rS+!R+');
        Cell('USq', '', '', true, 'ipH+U+rS+H+q+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Test3_7()
    begin
        Cell('Uqo', '', '', true, 'ipH+U+H+q+H+oip+.');
        Cell('Uqo', '', 'T', false, 'ipHUHqH!B');
        Cell('UqU', '', '', true, 'ipH+U+H+q+H+U+.');
        Cell('UqU', '', 'T', false, 'ipHUHqH!B');
        Cell('UqX', '', '', true, 'ipH+U+H+q+H-X-.');
        Cell('UqW', '', '', true, 'ipH+U+H+q+H-W-.');
        Cell('UqS', '', '', true, 'ipH+U+H+q+rS+.');
        Cell('Uqq', '', '', true, 'ipH+U+H+q+H+q+.');
        Cell('Uoo', '', '', true, 'ipH+U+H+oip+H+oip+.');
        Cell('Uoo', '', 'T', false, 'ipHUHoipH!B');
        Cell('UoU', '', '', true, 'ipH+U+H+oip+H+U+.');
        Cell('UoU', '', 'T', false, 'ipHUHoipH!B');
        Cell('UoX', '', '', true, 'ipH+U+H+oip+H-X-.');
        Cell('UoW', '', '', true, 'ipH+U+H+oip+H-W-.');
        Cell('UoS', '', '', true, 'ipH+U+H+oip+rS+.');
        Cell('Uoq', '', '', true, 'ipH+U+H+oip+H+q+.');
        Cell('UUo', '', '', true, 'ipH+U+H+U+H+oip+.');
        Cell('UUo', '', 'T', false, 'ipHUHUH!B');
        Cell('UUU', '', '', true, 'ipH+U+H+U+H+U+.');
        Cell('UUU', '', 'T', false, 'ipHUHUH!B');
        Cell('UUX', '', '', true, 'ipH+U+H+U+H-X-.');
        Cell('UUW', '', '', true, 'ipH+U+H+U+H-W-.');
        Cell('UUS', '', '', true, 'ipH+U+H+U+rS+.');
        Cell('UUq', '', '', true, 'ipH+U+H+U+H+q+.');
        Cell('X1o', '', '', true, 'ipH-X-1+H+oip+.');
        Cell('X1o', '', 'T', false, 'ipHX1H!B');
        Cell('X1U', '', '', true, 'ipH-X-1+H+U+.');
        Cell('X1U', '', 'T', false, 'ipHX1H!B');
        Cell('X1X', '', '', true, 'ipH-X-1+H-X-.');
        Cell('X1W', '', '', true, 'ipH-X-1+H-W-.');
        Cell('X1S', '', '', true, 'ipH-X-1+rS+.');
        Cell('X1q', '', '', true, 'ipH-X-1+H+q+.');
        Cell('X0o', '', '', true, 'ipH-X-0-H-oip+.');
        Cell('X0o', '', 'T', false, 'ipHX0Hwo.');
        Cell('X0U', '', '', true, 'ipH-X-0-H-U-.');
        Cell('X0U', '', 'T', false, 'ipHX0HwU.');
        Cell('X0X', '', '', true, 'ipH-X-0-H-X-.');
        Cell('X0W', '', '', true, 'ipH-X-0-H-W-.');
        Cell('X0S', '', '', true, 'ipH-X-0-rS-.');
        Cell('X0q', '', '', true, 'ipH-X-0-H+q+.');
        Cell('W1o', '', '', true, 'ipH-W-1+H+oip+.');
        Cell('W1o', '', 'T', false, 'ipHW1H!B');
        Cell('W1U', '', '', true, 'ipH-W-1+H+U+.');
        Cell('W1U', '', 'T', false, 'ipHW1H!B');
        Cell('W1X', '', '', true, 'ipH-W-1+H-X-.');
        Cell('W1W', '', '', true, 'ipH-W-1+H-W-.');
        Cell('W1S', '', '', true, 'ipH-W-1+rS+.');
        Cell('W1q', '', '', true, 'ipH-W-1+H+q+.');
        Cell('W0o', '', '', true, 'ipH-W-0-H-oip+.');
        Cell('W0o', '', 'T', false, 'ipHW0Hwo.');
        Cell('W0U', '', '', true, 'ipH-W-0-H-U-.');
        Cell('W0U', '', 'T', false, 'ipHW0HwU.');
        Cell('W0X', '', '', true, 'ipH-W-0-H-X-.');
        Cell('W0W', '', '', true, 'ipH-W-0-H-W-.');
        Cell('W0S', '', '', true, 'ipH-W-0-rS-.');
        Cell('W0q', '', '', true, 'ipH-W-0-H+q+.');
        Cell('S1o', '', '', true, 'iprS+1+H+oip+.');
        Cell('S1o', '', 'T', false, 'iprS1H!B');
        Cell('S1U', '', '', true, 'iprS+1+H+U+.');
        Cell('S1U', '', 'T', false, 'iprS1H!B');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Test3_8()
    begin
        Cell('S1X', '', '', true, 'iprS+1+H-X-.');
        Cell('S1W', '', '', true, 'iprS+1+H-W-.');
        Cell('S1S', '', '', true, 'iprS+1+!R+');
        Cell('S1q', '', '', true, 'iprS+1+H+q+.');
        Cell('S0o', '', '', true, 'iprS+0-H-oip+.');
        Cell('S0o', '', 'T', false, 'iprS0Hwo.');
        Cell('S0U', '', '', true, 'iprS+0-H-U-.');
        Cell('S0U', '', 'T', false, 'iprS0HwU.');
        Cell('S0X', '', '', true, 'iprS+0-H-X-.');
        Cell('S0W', '', '', true, 'iprS+0-H-W-.');
        Cell('S0S', '', '', true, 'iprS+0-!R-');
        Cell('S0q', '', '', true, 'iprS+0-H+q+.');
        Cell('q1o', '', '', true, 'ipH+q+1+H+oip+.');
        Cell('q1o', '', 'T', false, 'ipHq1H!B');
        Cell('q1U', '', '', true, 'ipH+q+1+H+U+.');
        Cell('q1U', '', 'T', false, 'ipHq1H!B');
        Cell('q1X', '', '', true, 'ipH+q+1+H-X-.');
        Cell('q1W', '', '', true, 'ipH+q+1+H-W-.');
        Cell('q1S', '', '', true, 'ipH+q+1+rS+.');
        Cell('q1q', '', '', true, 'ipH+q+1+H+q+.');
        Cell('q0o', '', '', true, 'ipH+q+0-H-oip+.');
        Cell('q0o', '', 'T', false, 'ipHq0Hwo.');
        Cell('q0U', '', '', true, 'ipH+q+0-H-U-.');
        Cell('q0U', '', 'T', false, 'ipHq0HwU.');
        Cell('q0X', '', '', true, 'ipH+q+0-H-X-.');
        Cell('q0W', '', '', true, 'ipH+q+0-H-W-.');
        Cell('q0S', '', '', true, 'ipH+q+0-rS-.');
        Cell('q0q', '', '', true, 'ipH+q+0-H+q+.');
        Cell('o1o', '', '', true, 'ipH+oip+1+H+oip+.');
        Cell('o1o', '', 'T', false, 'ipHoip1H!B');
        Cell('o1U', '', '', true, 'ipH+oip+1+H+U+.');
        Cell('o1U', '', 'T', false, 'ipHoip1H!B');
        Cell('o1X', '', '', true, 'ipH+oip+1+H-X-.');
        Cell('o1W', '', '', true, 'ipH+oip+1+H-W-.');
        Cell('o1S', '', '', true, 'ipH+oip+1+rS+.');
        Cell('o1q', '', '', true, 'ipH+oip+1+H+q+.');
        Cell('o0o', '', '', true, 'ipH+oip+0-H-oip+.');
        Cell('o0o', '', 'T', false, 'ipHoip0Hwo.');
        Cell('o0U', '', '', true, 'ipH+oip+0-H-U-.');
        Cell('o0U', '', 'T', false, 'ipHoip0HwU.');
        Cell('o0X', '', '', true, 'ipH+oip+0-H-X-.');
        Cell('o0W', '', '', true, 'ipH+oip+0-H-W-.');
        Cell('o0S', '', '', true, 'ipH+oip+0-rS-.');
        Cell('o0q', '', '', true, 'ipH+oip+0-H+q+.');
        Cell('U1o', '', '', true, 'ipH+U+1+H+oip+.');
        Cell('U1o', '', 'T', false, 'ipHU1H!B');
        Cell('U1U', '', '', true, 'ipH+U+1+H+U+.');
        Cell('U1U', '', 'T', false, 'ipHU1H!B');
        Cell('U1X', '', '', true, 'ipH+U+1+H-X-.');
        Cell('U1W', '', '', true, 'ipH+U+1+H-W-.');
        Cell('U1S', '', '', true, 'ipH+U+1+rS+.');
        Cell('U1q', '', '', true, 'ipH+U+1+H+q+.');
        Cell('U0o', '', '', true, 'ipH+U+0-H-oip+.');
        Cell('U0o', '', 'T', false, 'ipHU0Hwo.');
        Cell('U0U', '', '', true, 'ipH+U+0-H-U-.');
        Cell('U0U', '', 'T', false, 'ipHU0HwU.');
        Cell('U0X', '', '', true, 'ipH+U+0-H-X-.');
        Cell('U0W', '', '', true, 'ipH+U+0-H-W-.');
        Cell('U0S', '', '', true, 'ipH+U+0-rS-.');
        Cell('U0q', '', '', true, 'ipH+U+0-H+q+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Handed3_n_1()
    begin
        Cell('n', '1Xo', '', true, 'ipH+1+H-X-H-oip+nip+.');
        Cell('n', '1Xo', 'H', false, 'ipH1HXH!B');
        Cell('n', '1XU', '', true, 'ipH+1+H-X-H-U-nip+.');
        Cell('n', '1XU', 'H', false, 'ipH1HXH!B');
        Cell('n', '1XX', '', true, 'ipH+1+H-X-H-X-nip+.');
        Cell('n', '1XW', '', true, 'ipH+1+H-X-H-W-nip+.');
        Cell('n', '1XS', '', true, 'ipH+1+H-X-rS-nip+.');
        Cell('n', '1Xq', '', true, 'ipH+1+H-X-H+q+nip+.');
        Cell('n', '1Wo', '', true, 'ipH+1+H-W-H-oip+nip+.');
        Cell('n', '1Wo', 'H', false, 'ipH1HWH!B');
        Cell('n', '1WU', '', true, 'ipH+1+H-W-H-U-nip+.');
        Cell('n', '1WU', 'H', false, 'ipH1HWH!B');
        Cell('n', '1WX', '', true, 'ipH+1+H-W-H-X-nip+.');
        Cell('n', '1WW', '', true, 'ipH+1+H-W-H-W-nip+.');
        Cell('n', '1WS', '', true, 'ipH+1+H-W-rS-nip+.');
        Cell('n', '1Wq', '', true, 'ipH+1+H-W-H+q+nip+.');
        Cell('n', '1So', '', true, 'ipH+1+rS+H+oip+nip+.');
        Cell('n', '1So', 'H', false, 'ipH1rSH!B');
        Cell('n', '1SU', '', true, 'ipH+1+rS+H+U+nip+.');
        Cell('n', '1SU', 'H', false, 'ipH1rSH!B');
        Cell('n', '1SX', '', true, 'ipH+1+rS+H-X-nip+.');
        Cell('n', '1SW', '', true, 'ipH+1+rS+H-W-nip+.');
        Cell('n', '1SS', '', true, 'ipH+1+rS+!Rip+');
        Cell('n', '1Sq', '', true, 'ipH+1+rS+H+q+nip+.');
        Cell('n', '1qo', '', true, 'ipH+1+H+q+H+oip+nip+.');
        Cell('n', '1qo', 'H', false, 'ipH1HqH!B');
        Cell('n', '1qU', '', true, 'ipH+1+H+q+H+U+nip+.');
        Cell('n', '1qU', 'H', false, 'ipH1HqH!B');
        Cell('n', '1qX', '', true, 'ipH+1+H+q+H-X-nip+.');
        Cell('n', '1qW', '', true, 'ipH+1+H+q+H-W-nip+.');
        Cell('n', '1qS', '', true, 'ipH+1+H+q+rS+nip+.');
        Cell('n', '1qq', '', true, 'ipH+1+H+q+H+q+nip+.');
        Cell('n', '1oo', '', true, 'ipH+1+H+oip+H+oip+nip+.');
        Cell('n', '1oo', 'H', false, 'ipH1HoipH!B');
        Cell('n', '1oU', '', true, 'ipH+1+H+oip+H+U+nip+.');
        Cell('n', '1oU', 'H', false, 'ipH1HoipH!B');
        Cell('n', '1oX', '', true, 'ipH+1+H+oip+H-X-nip+.');
        Cell('n', '1oW', '', true, 'ipH+1+H+oip+H-W-nip+.');
        Cell('n', '1oS', '', true, 'ipH+1+H+oip+rS+nip+.');
        Cell('n', '1oq', '', true, 'ipH+1+H+oip+H+q+nip+.');
        Cell('n', '1Uo', '', true, 'ipH+1+H+U+H+oip+nip+.');
        Cell('n', '1Uo', 'H', false, 'ipH1HUH!B');
        Cell('n', '1UU', '', true, 'ipH+1+H+U+H+U+nip+.');
        Cell('n', '1UU', 'H', false, 'ipH1HUH!B');
        Cell('n', '1UX', '', true, 'ipH+1+H+U+H-X-nip+.');
        Cell('n', '1UW', '', true, 'ipH+1+H+U+H-W-nip+.');
        Cell('n', '1US', '', true, 'ipH+1+H+U+rS+nip+.');
        Cell('n', '1Uq', '', true, 'ipH+1+H+U+H+q+nip+.');
        Cell('n', '0Xo', '', true, 'ipH+0-H-X-H-oip+nip+.');
        Cell('n', '0Xo', 'H', false, 'ipH0HXH!B');
        Cell('n', '0XU', '', true, 'ipH+0-H-X-H-U-nip+.');
        Cell('n', '0XU', 'H', false, 'ipH0HXH!B');
        Cell('n', '0XX', '', true, 'ipH+0-H-X-H-X-nip+.');
        Cell('n', '0XW', '', true, 'ipH+0-H-X-H-W-nip+.');
        Cell('n', '0XS', '', true, 'ipH+0-H-X-rS-nip+.');
        Cell('n', '0Xq', '', true, 'ipH+0-H-X-H+q+nip+.');
        Cell('n', '0Wo', '', true, 'ipH+0-H-W-H-oip+nip+.');
        Cell('n', '0Wo', 'H', false, 'ipH0HWH!B');
        Cell('n', '0WU', '', true, 'ipH+0-H-W-H-U-nip+.');
        Cell('n', '0WU', 'H', false, 'ipH0HWH!B');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Handed3_n_2()
    begin
        Cell('n', '0WX', '', true, 'ipH+0-H-W-H-X-nip+.');
        Cell('n', '0WW', '', true, 'ipH+0-H-W-H-W-nip+.');
        Cell('n', '0WS', '', true, 'ipH+0-H-W-rS-nip+.');
        Cell('n', '0Wq', '', true, 'ipH+0-H-W-H+q+nip+.');
        Cell('n', '0So', '', true, 'ipH+0-rS-H-oip+nip+.');
        Cell('n', '0So', 'H', false, 'ipH0rSH!B');
        Cell('n', '0SU', '', true, 'ipH+0-rS-H-U-nip+.');
        Cell('n', '0SU', 'H', false, 'ipH0rSH!B');
        Cell('n', '0SX', '', true, 'ipH+0-rS-H-X-nip+.');
        Cell('n', '0SW', '', true, 'ipH+0-rS-H-W-nip+.');
        Cell('n', '0SS', '', true, 'ipH+0-rS-!Rip+');
        Cell('n', '0Sq', '', true, 'ipH+0-rS-H+q+nip+.');
        Cell('n', '0qo', '', true, 'ipH+0-H+q+H+oip+nip+.');
        Cell('n', '0qo', 'H', false, 'ipH0HqH!B');
        Cell('n', '0qU', '', true, 'ipH+0-H+q+H+U+nip+.');
        Cell('n', '0qU', 'H', false, 'ipH0HqH!B');
        Cell('n', '0qX', '', true, 'ipH+0-H+q+H-X-nip+.');
        Cell('n', '0qW', '', true, 'ipH+0-H+q+H-W-nip+.');
        Cell('n', '0qS', '', true, 'ipH+0-H+q+rS+nip+.');
        Cell('n', '0qq', '', true, 'ipH+0-H+q+H+q+nip+.');
        Cell('n', '0oo', '', true, 'ipH+0-H-oip+H+oip+nip+.');
        Cell('n', '0oo', 'H', false, 'ipH0HoipH!B');
        Cell('n', '0oU', '', true, 'ipH+0-H-oip+H+U+nip+.');
        Cell('n', '0oU', 'H', false, 'ipH0HoipH!B');
        Cell('n', '0oX', '', true, 'ipH+0-H-oip+H-X-nip+.');
        Cell('n', '0oW', '', true, 'ipH+0-H-oip+H-W-nip+.');
        Cell('n', '0oS', '', true, 'ipH+0-H-oip+rS+nip+.');
        Cell('n', '0oq', '', true, 'ipH+0-H-oip+H+q+nip+.');
        Cell('n', '0Uo', '', true, 'ipH+0-H-U-H-oip+nip+.');
        Cell('n', '0Uo', 'H', false, 'ipH0HUH!B');
        Cell('n', '0UU', '', true, 'ipH+0-H-U-H-U-nip+.');
        Cell('n', '0UU', 'H', false, 'ipH0HUH!B');
        Cell('n', '0UX', '', true, 'ipH+0-H-U-H-X-nip+.');
        Cell('n', '0UW', '', true, 'ipH+0-H-U-H-W-nip+.');
        Cell('n', '0US', '', true, 'ipH+0-H-U-rS-nip+.');
        Cell('n', '0Uq', '', true, 'ipH+0-H-U-H+q+nip+.');
        Cell('n', 'XXo', '', true, 'ipH+H-X-H-X-H-oip+nip+.');
        Cell('n', 'XXo', 'H', false, 'ipHHXHXH!B');
        Cell('n', 'XXU', '', true, 'ipH+H-X-H-X-H-U-nip+.');
        Cell('n', 'XXU', 'H', false, 'ipHHXHXH!B');
        Cell('n', 'XXX', '', true, 'ipH+H-X-H-X-H-X-nip+.');
        Cell('n', 'XXW', '', true, 'ipH+H-X-H-X-H-W-nip+.');
        Cell('n', 'XXS', '', true, 'ipH+H-X-H-X-rS-nip+.');
        Cell('n', 'XXq', '', true, 'ipH+H-X-H-X-H+q+nip+.');
        Cell('n', 'XWo', '', true, 'ipH+H-X-H-W-H-oip+nip+.');
        Cell('n', 'XWo', 'H', false, 'ipHHXHWH!B');
        Cell('n', 'XWU', '', true, 'ipH+H-X-H-W-H-U-nip+.');
        Cell('n', 'XWU', 'H', false, 'ipHHXHWH!B');
        Cell('n', 'XWX', '', true, 'ipH+H-X-H-W-H-X-nip+.');
        Cell('n', 'XWW', '', true, 'ipH+H-X-H-W-H-W-nip+.');
        Cell('n', 'XWS', '', true, 'ipH+H-X-H-W-rS-nip+.');
        Cell('n', 'XWq', '', true, 'ipH+H-X-H-W-H+q+nip+.');
        Cell('n', 'XSo', '', true, 'ipH+H-X-rS-H-oip+nip+.');
        Cell('n', 'XSo', 'H', false, 'ipHHXrSH!B');
        Cell('n', 'XSU', '', true, 'ipH+H-X-rS-H-U-nip+.');
        Cell('n', 'XSU', 'H', false, 'ipHHXrSH!B');
        Cell('n', 'XSX', '', true, 'ipH+H-X-rS-H-X-nip+.');
        Cell('n', 'XSW', '', true, 'ipH+H-X-rS-H-W-nip+.');
        Cell('n', 'XSS', '', true, 'ipH+H-X-rS-!Rip+');
        Cell('n', 'XSq', '', true, 'ipH+H-X-rS-H+q+nip+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Handed3_n_3()
    begin
        Cell('n', 'Xqo', '', true, 'ipH+H-X-H+q+H+oip+nip+.');
        Cell('n', 'Xqo', 'H', false, 'ipHHXHqH!B');
        Cell('n', 'XqU', '', true, 'ipH+H-X-H+q+H+U+nip+.');
        Cell('n', 'XqU', 'H', false, 'ipHHXHqH!B');
        Cell('n', 'XqX', '', true, 'ipH+H-X-H+q+H-X-nip+.');
        Cell('n', 'XqW', '', true, 'ipH+H-X-H+q+H-W-nip+.');
        Cell('n', 'XqS', '', true, 'ipH+H-X-H+q+rS+nip+.');
        Cell('n', 'Xqq', '', true, 'ipH+H-X-H+q+H+q+nip+.');
        Cell('n', 'Xoo', '', true, 'ipH+H-X-H-oip+H+oip+nip+.');
        Cell('n', 'Xoo', 'H', false, 'ipHHXHoipH!B');
        Cell('n', 'XoU', '', true, 'ipH+H-X-H-oip+H+U+nip+.');
        Cell('n', 'XoU', 'H', false, 'ipHHXHoipH!B');
        Cell('n', 'XoX', '', true, 'ipH+H-X-H-oip+H-X-nip+.');
        Cell('n', 'XoW', '', true, 'ipH+H-X-H-oip+H-W-nip+.');
        Cell('n', 'XoS', '', true, 'ipH+H-X-H-oip+rS+nip+.');
        Cell('n', 'Xoq', '', true, 'ipH+H-X-H-oip+H+q+nip+.');
        Cell('n', 'XUo', '', true, 'ipH+H-X-H-U-H-oip+nip+.');
        Cell('n', 'XUo', 'H', false, 'ipHHXHUH!B');
        Cell('n', 'XUU', '', true, 'ipH+H-X-H-U-H-U-nip+.');
        Cell('n', 'XUU', 'H', false, 'ipHHXHUH!B');
        Cell('n', 'XUX', '', true, 'ipH+H-X-H-U-H-X-nip+.');
        Cell('n', 'XUW', '', true, 'ipH+H-X-H-U-H-W-nip+.');
        Cell('n', 'XUS', '', true, 'ipH+H-X-H-U-rS-nip+.');
        Cell('n', 'XUq', '', true, 'ipH+H-X-H-U-H+q+nip+.');
        Cell('n', 'WXo', '', true, 'ipH+H-W-H-X-H-oip+nip+.');
        Cell('n', 'WXo', 'H', false, 'ipHHWHXH!B');
        Cell('n', 'WXU', '', true, 'ipH+H-W-H-X-H-U-nip+.');
        Cell('n', 'WXU', 'H', false, 'ipHHWHXH!B');
        Cell('n', 'WXX', '', true, 'ipH+H-W-H-X-H-X-nip+.');
        Cell('n', 'WXW', '', true, 'ipH+H-W-H-X-H-W-nip+.');
        Cell('n', 'WXS', '', true, 'ipH+H-W-H-X-rS-nip+.');
        Cell('n', 'WXq', '', true, 'ipH+H-W-H-X-H+q+nip+.');
        Cell('n', 'WWo', '', true, 'ipH+H-W-H-W-H-oip+nip+.');
        Cell('n', 'WWo', 'H', false, 'ipHHWHWH!B');
        Cell('n', 'WWU', '', true, 'ipH+H-W-H-W-H-U-nip+.');
        Cell('n', 'WWU', 'H', false, 'ipHHWHWH!B');
        Cell('n', 'WWX', '', true, 'ipH+H-W-H-W-H-X-nip+.');
        Cell('n', 'WWW', '', true, 'ipH+H-W-H-W-H-W-nip+.');
        Cell('n', 'WWS', '', true, 'ipH+H-W-H-W-rS-nip+.');
        Cell('n', 'WWq', '', true, 'ipH+H-W-H-W-H+q+nip+.');
        Cell('n', 'WSo', '', true, 'ipH+H-W-rS-H-oip+nip+.');
        Cell('n', 'WSo', 'H', false, 'ipHHWrSH!B');
        Cell('n', 'WSU', '', true, 'ipH+H-W-rS-H-U-nip+.');
        Cell('n', 'WSU', 'H', false, 'ipHHWrSH!B');
        Cell('n', 'WSX', '', true, 'ipH+H-W-rS-H-X-nip+.');
        Cell('n', 'WSW', '', true, 'ipH+H-W-rS-H-W-nip+.');
        Cell('n', 'WSS', '', true, 'ipH+H-W-rS-!Rip+');
        Cell('n', 'WSq', '', true, 'ipH+H-W-rS-H+q+nip+.');
        Cell('n', 'Wqo', '', true, 'ipH+H-W-H+q+H+oip+nip+.');
        Cell('n', 'Wqo', 'H', false, 'ipHHWHqH!B');
        Cell('n', 'WqU', '', true, 'ipH+H-W-H+q+H+U+nip+.');
        Cell('n', 'WqU', 'H', false, 'ipHHWHqH!B');
        Cell('n', 'WqX', '', true, 'ipH+H-W-H+q+H-X-nip+.');
        Cell('n', 'WqW', '', true, 'ipH+H-W-H+q+H-W-nip+.');
        Cell('n', 'WqS', '', true, 'ipH+H-W-H+q+rS+nip+.');
        Cell('n', 'Wqq', '', true, 'ipH+H-W-H+q+H+q+nip+.');
        Cell('n', 'Woo', '', true, 'ipH+H-W-H-oip+H+oip+nip+.');
        Cell('n', 'Woo', 'H', false, 'ipHHWHoipH!B');
        Cell('n', 'WoU', '', true, 'ipH+H-W-H-oip+H+U+nip+.');
        Cell('n', 'WoU', 'H', false, 'ipHHWHoipH!B');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Handed3_n_4()
    begin
        Cell('n', 'WoX', '', true, 'ipH+H-W-H-oip+H-X-nip+.');
        Cell('n', 'WoW', '', true, 'ipH+H-W-H-oip+H-W-nip+.');
        Cell('n', 'WoS', '', true, 'ipH+H-W-H-oip+rS+nip+.');
        Cell('n', 'Woq', '', true, 'ipH+H-W-H-oip+H+q+nip+.');
        Cell('n', 'WUo', '', true, 'ipH+H-W-H-U-H-oip+nip+.');
        Cell('n', 'WUo', 'H', false, 'ipHHWHUH!B');
        Cell('n', 'WUU', '', true, 'ipH+H-W-H-U-H-U-nip+.');
        Cell('n', 'WUU', 'H', false, 'ipHHWHUH!B');
        Cell('n', 'WUX', '', true, 'ipH+H-W-H-U-H-X-nip+.');
        Cell('n', 'WUW', '', true, 'ipH+H-W-H-U-H-W-nip+.');
        Cell('n', 'WUS', '', true, 'ipH+H-W-H-U-rS-nip+.');
        Cell('n', 'WUq', '', true, 'ipH+H-W-H-U-H+q+nip+.');
        Cell('n', 'SXo', '', true, 'ipH+rS+H-X-H-oip+nip+.');
        Cell('n', 'SXo', 'H', false, 'ipHrSHXH!B');
        Cell('n', 'SXU', '', true, 'ipH+rS+H-X-H-U-nip+.');
        Cell('n', 'SXU', 'H', false, 'ipHrSHXH!B');
        Cell('n', 'SXX', '', true, 'ipH+rS+H-X-H-X-nip+.');
        Cell('n', 'SXW', '', true, 'ipH+rS+H-X-H-W-nip+.');
        Cell('n', 'SXS', '', true, 'ipH+rS+H-X-!Rip+');
        Cell('n', 'SXq', '', true, 'ipH+rS+H-X-H+q+nip+.');
        Cell('n', 'SWo', '', true, 'ipH+rS+H-W-H-oip+nip+.');
        Cell('n', 'SWo', 'H', false, 'ipHrSHWH!B');
        Cell('n', 'SWU', '', true, 'ipH+rS+H-W-H-U-nip+.');
        Cell('n', 'SWU', 'H', false, 'ipHrSHWH!B');
        Cell('n', 'SWX', '', true, 'ipH+rS+H-W-H-X-nip+.');
        Cell('n', 'SWW', '', true, 'ipH+rS+H-W-H-W-nip+.');
        Cell('n', 'SWS', '', true, 'ipH+rS+H-W-!Rip+');
        Cell('n', 'SWq', '', true, 'ipH+rS+H-W-H+q+nip+.');
        Cell('n', 'SSo', '', true, 'ipH+rS+!Rip+');
        Cell('n', 'SSo', 'H', false, 'ipHrS!R');
        Cell('n', 'SSU', '', true, 'ipH+rS+!Rip+');
        Cell('n', 'SSU', 'H', false, 'ipHrS!R');
        Cell('n', 'SSX', '', true, 'ipH+rS+!Rip+');
        Cell('n', 'SSW', '', true, 'ipH+rS+!Rip+');
        Cell('n', 'SSS', '', true, 'ipH+rS+!Rip+');
        Cell('n', 'SSq', '', true, 'ipH+rS+!Rip+');
        Cell('n', 'Sqo', '', true, 'ipH+rS+H+q+H+oip+nip+.');
        Cell('n', 'Sqo', 'H', false, 'ipHrSHqH!B');
        Cell('n', 'SqU', '', true, 'ipH+rS+H+q+H+U+nip+.');
        Cell('n', 'SqU', 'H', false, 'ipHrSHqH!B');
        Cell('n', 'SqX', '', true, 'ipH+rS+H+q+H-X-nip+.');
        Cell('n', 'SqW', '', true, 'ipH+rS+H+q+H-W-nip+.');
        Cell('n', 'SqS', '', true, 'ipH+rS+H+q+!Rip+');
        Cell('n', 'Sqq', '', true, 'ipH+rS+H+q+H+q+nip+.');
        Cell('n', 'Soo', '', true, 'ipH+rS+H+oip+H+oip+nip+.');
        Cell('n', 'Soo', 'H', false, 'ipHrSHoipH!B');
        Cell('n', 'SoU', '', true, 'ipH+rS+H+oip+H+U+nip+.');
        Cell('n', 'SoU', 'H', false, 'ipHrSHoipH!B');
        Cell('n', 'SoX', '', true, 'ipH+rS+H+oip+H-X-nip+.');
        Cell('n', 'SoW', '', true, 'ipH+rS+H+oip+H-W-nip+.');
        Cell('n', 'SoS', '', true, 'ipH+rS+H+oip+rS+nip+.');
        Cell('n', 'Soq', '', true, 'ipH+rS+H+oip+H+q+nip+.');
        Cell('n', 'SUo', '', true, 'ipH+rS+H+U+H+oip+nip+.');
        Cell('n', 'SUo', 'H', false, 'ipHrSHUH!B');
        Cell('n', 'SUU', '', true, 'ipH+rS+H+U+H+U+nip+.');
        Cell('n', 'SUU', 'H', false, 'ipHrSHUH!B');
        Cell('n', 'SUX', '', true, 'ipH+rS+H+U+H-X-nip+.');
        Cell('n', 'SUW', '', true, 'ipH+rS+H+U+H-W-nip+.');
        Cell('n', 'SUS', '', true, 'ipH+rS+H+U+!Rip+');
        Cell('n', 'SUq', '', true, 'ipH+rS+H+U+H+q+nip+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Handed3_n_5()
    begin
        Cell('n', 'qXo', '', true, 'ipH+H+q+H-X-H-oip+nip+.');
        Cell('n', 'qXo', 'H', false, 'ipHHqHXH!B');
        Cell('n', 'qXU', '', true, 'ipH+H+q+H-X-H-U-nip+.');
        Cell('n', 'qXU', 'H', false, 'ipHHqHXH!B');
        Cell('n', 'qXX', '', true, 'ipH+H+q+H-X-H-X-nip+.');
        Cell('n', 'qXW', '', true, 'ipH+H+q+H-X-H-W-nip+.');
        Cell('n', 'qXS', '', true, 'ipH+H+q+H-X-rS-nip+.');
        Cell('n', 'qXq', '', true, 'ipH+H+q+H-X-H+q+nip+.');
        Cell('n', 'qWo', '', true, 'ipH+H+q+H-W-H-oip+nip+.');
        Cell('n', 'qWo', 'H', false, 'ipHHqHWH!B');
        Cell('n', 'qWU', '', true, 'ipH+H+q+H-W-H-U-nip+.');
        Cell('n', 'qWU', 'H', false, 'ipHHqHWH!B');
        Cell('n', 'qWX', '', true, 'ipH+H+q+H-W-H-X-nip+.');
        Cell('n', 'qWW', '', true, 'ipH+H+q+H-W-H-W-nip+.');
        Cell('n', 'qWS', '', true, 'ipH+H+q+H-W-rS-nip+.');
        Cell('n', 'qWq', '', true, 'ipH+H+q+H-W-H+q+nip+.');
        Cell('n', 'qSo', '', true, 'ipH+H+q+rS+H+oip+nip+.');
        Cell('n', 'qSo', 'H', false, 'ipHHqrSH!B');
        Cell('n', 'qSU', '', true, 'ipH+H+q+rS+H+U+nip+.');
        Cell('n', 'qSU', 'H', false, 'ipHHqrSH!B');
        Cell('n', 'qSX', '', true, 'ipH+H+q+rS+H-X-nip+.');
        Cell('n', 'qSW', '', true, 'ipH+H+q+rS+H-W-nip+.');
        Cell('n', 'qSS', '', true, 'ipH+H+q+rS+!Rip+');
        Cell('n', 'qSq', '', true, 'ipH+H+q+rS+H+q+nip+.');
        Cell('n', 'qqo', '', true, 'ipH+H+q+H+q+H+oip+nip+.');
        Cell('n', 'qqo', 'H', false, 'ipHHqHqH!B');
        Cell('n', 'qqU', '', true, 'ipH+H+q+H+q+H+U+nip+.');
        Cell('n', 'qqU', 'H', false, 'ipHHqHqH!B');
        Cell('n', 'qqX', '', true, 'ipH+H+q+H+q+H-X-nip+.');
        Cell('n', 'qqW', '', true, 'ipH+H+q+H+q+H-W-nip+.');
        Cell('n', 'qqS', '', true, 'ipH+H+q+H+q+rS+nip+.');
        Cell('n', 'qqq', '', true, 'ipH+H+q+H+q+H+q+nip+.');
        Cell('n', 'qoo', '', true, 'ipH+H+q+H+oip+H+oip+nip+.');
        Cell('n', 'qoo', 'H', false, 'ipHHqHoipH!B');
        Cell('n', 'qoU', '', true, 'ipH+H+q+H+oip+H+U+nip+.');
        Cell('n', 'qoU', 'H', false, 'ipHHqHoipH!B');
        Cell('n', 'qoX', '', true, 'ipH+H+q+H+oip+H-X-nip+.');
        Cell('n', 'qoW', '', true, 'ipH+H+q+H+oip+H-W-nip+.');
        Cell('n', 'qoS', '', true, 'ipH+H+q+H+oip+rS+nip+.');
        Cell('n', 'qoq', '', true, 'ipH+H+q+H+oip+H+q+nip+.');
        Cell('n', 'qUo', '', true, 'ipH+H+q+H+U+H+oip+nip+.');
        Cell('n', 'qUo', 'H', false, 'ipHHqHUH!B');
        Cell('n', 'qUU', '', true, 'ipH+H+q+H+U+H+U+nip+.');
        Cell('n', 'qUU', 'H', false, 'ipHHqHUH!B');
        Cell('n', 'qUX', '', true, 'ipH+H+q+H+U+H-X-nip+.');
        Cell('n', 'qUW', '', true, 'ipH+H+q+H+U+H-W-nip+.');
        Cell('n', 'qUS', '', true, 'ipH+H+q+H+U+rS+nip+.');
        Cell('n', 'qUq', '', true, 'ipH+H+q+H+U+H+q+nip+.');
        Cell('n', 'oXo', '', true, 'ipH+H+oip+H-X-H-oip+nip+.');
        Cell('n', 'oXo', 'H', false, 'ipHHoipHXH!B');
        Cell('n', 'oXU', '', true, 'ipH+H+oip+H-X-H-U-nip+.');
        Cell('n', 'oXU', 'H', false, 'ipHHoipHXH!B');
        Cell('n', 'oXX', '', true, 'ipH+H+oip+H-X-H-X-nip+.');
        Cell('n', 'oXW', '', true, 'ipH+H+oip+H-X-H-W-nip+.');
        Cell('n', 'oXS', '', true, 'ipH+H+oip+H-X-rS-nip+.');
        Cell('n', 'oXq', '', true, 'ipH+H+oip+H-X-H+q+nip+.');
        Cell('n', 'oWo', '', true, 'ipH+H+oip+H-W-H-oip+nip+.');
        Cell('n', 'oWo', 'H', false, 'ipHHoipHWH!B');
        Cell('n', 'oWU', '', true, 'ipH+H+oip+H-W-H-U-nip+.');
        Cell('n', 'oWU', 'H', false, 'ipHHoipHWH!B');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Handed3_n_6()
    begin
        Cell('n', 'oWX', '', true, 'ipH+H+oip+H-W-H-X-nip+.');
        Cell('n', 'oWW', '', true, 'ipH+H+oip+H-W-H-W-nip+.');
        Cell('n', 'oWS', '', true, 'ipH+H+oip+H-W-rS-nip+.');
        Cell('n', 'oWq', '', true, 'ipH+H+oip+H-W-H+q+nip+.');
        Cell('n', 'oSo', '', true, 'ipH+H+oip+rS+H+oip+nip+.');
        Cell('n', 'oSo', 'H', false, 'ipHHoiprSH!B');
        Cell('n', 'oSU', '', true, 'ipH+H+oip+rS+H+U+nip+.');
        Cell('n', 'oSU', 'H', false, 'ipHHoiprSH!B');
        Cell('n', 'oSX', '', true, 'ipH+H+oip+rS+H-X-nip+.');
        Cell('n', 'oSW', '', true, 'ipH+H+oip+rS+H-W-nip+.');
        Cell('n', 'oSS', '', true, 'ipH+H+oip+rS+!Rip+');
        Cell('n', 'oSq', '', true, 'ipH+H+oip+rS+H+q+nip+.');
        Cell('n', 'oqo', '', true, 'ipH+H+oip+H+q+H+oip+nip+.');
        Cell('n', 'oqo', 'H', false, 'ipHHoipHqH!B');
        Cell('n', 'oqU', '', true, 'ipH+H+oip+H+q+H+U+nip+.');
        Cell('n', 'oqU', 'H', false, 'ipHHoipHqH!B');
        Cell('n', 'oqX', '', true, 'ipH+H+oip+H+q+H-X-nip+.');
        Cell('n', 'oqW', '', true, 'ipH+H+oip+H+q+H-W-nip+.');
        Cell('n', 'oqS', '', true, 'ipH+H+oip+H+q+rS+nip+.');
        Cell('n', 'oqq', '', true, 'ipH+H+oip+H+q+H+q+nip+.');
        Cell('n', 'ooo', '', true, 'ipH+H+oip+H+oip+H+oip+nip+.');
        Cell('n', 'ooo', 'H', false, 'ipHHoipHoipH!B');
        Cell('n', 'ooU', '', true, 'ipH+H+oip+H+oip+H+U+nip+.');
        Cell('n', 'ooU', 'H', false, 'ipHHoipHoipH!B');
        Cell('n', 'ooX', '', true, 'ipH+H+oip+H+oip+H-X-nip+.');
        Cell('n', 'ooW', '', true, 'ipH+H+oip+H+oip+H-W-nip+.');
        Cell('n', 'ooS', '', true, 'ipH+H+oip+H+oip+rS+nip+.');
        Cell('n', 'ooq', '', true, 'ipH+H+oip+H+oip+H+q+nip+.');
        Cell('n', 'oUo', '', true, 'ipH+H+oip+H+U+H+oip+nip+.');
        Cell('n', 'oUo', 'H', false, 'ipHHoipHUH!B');
        Cell('n', 'oUU', '', true, 'ipH+H+oip+H+U+H+U+nip+.');
        Cell('n', 'oUU', 'H', false, 'ipHHoipHUH!B');
        Cell('n', 'oUX', '', true, 'ipH+H+oip+H+U+H-X-nip+.');
        Cell('n', 'oUW', '', true, 'ipH+H+oip+H+U+H-W-nip+.');
        Cell('n', 'oUS', '', true, 'ipH+H+oip+H+U+rS+nip+.');
        Cell('n', 'oUq', '', true, 'ipH+H+oip+H+U+H+q+nip+.');
        Cell('n', 'UXo', '', true, 'ipH+H+U+H-X-H-oip+nip+.');
        Cell('n', 'UXo', 'H', false, 'ipHHUHXH!B');
        Cell('n', 'UXU', '', true, 'ipH+H+U+H-X-H-U-nip+.');
        Cell('n', 'UXU', 'H', false, 'ipHHUHXH!B');
        Cell('n', 'UXX', '', true, 'ipH+H+U+H-X-H-X-nip+.');
        Cell('n', 'UXW', '', true, 'ipH+H+U+H-X-H-W-nip+.');
        Cell('n', 'UXS', '', true, 'ipH+H+U+H-X-rS-nip+.');
        Cell('n', 'UXq', '', true, 'ipH+H+U+H-X-H+q+nip+.');
        Cell('n', 'UWo', '', true, 'ipH+H+U+H-W-H-oip+nip+.');
        Cell('n', 'UWo', 'H', false, 'ipHHUHWH!B');
        Cell('n', 'UWU', '', true, 'ipH+H+U+H-W-H-U-nip+.');
        Cell('n', 'UWU', 'H', false, 'ipHHUHWH!B');
        Cell('n', 'UWX', '', true, 'ipH+H+U+H-W-H-X-nip+.');
        Cell('n', 'UWW', '', true, 'ipH+H+U+H-W-H-W-nip+.');
        Cell('n', 'UWS', '', true, 'ipH+H+U+H-W-rS-nip+.');
        Cell('n', 'UWq', '', true, 'ipH+H+U+H-W-H+q+nip+.');
        Cell('n', 'USo', '', true, 'ipH+H+U+rS+H+oip+nip+.');
        Cell('n', 'USo', 'H', false, 'ipHHUrSH!B');
        Cell('n', 'USU', '', true, 'ipH+H+U+rS+H+U+nip+.');
        Cell('n', 'USU', 'H', false, 'ipHHUrSH!B');
        Cell('n', 'USX', '', true, 'ipH+H+U+rS+H-X-nip+.');
        Cell('n', 'USW', '', true, 'ipH+H+U+rS+H-W-nip+.');
        Cell('n', 'USS', '', true, 'ipH+H+U+rS+!Rip+');
        Cell('n', 'USq', '', true, 'ipH+H+U+rS+H+q+nip+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Handed3_n_7()
    begin
        Cell('n', 'Uqo', '', true, 'ipH+H+U+H+q+H+oip+nip+.');
        Cell('n', 'Uqo', 'H', false, 'ipHHUHqH!B');
        Cell('n', 'UqU', '', true, 'ipH+H+U+H+q+H+U+nip+.');
        Cell('n', 'UqU', 'H', false, 'ipHHUHqH!B');
        Cell('n', 'UqX', '', true, 'ipH+H+U+H+q+H-X-nip+.');
        Cell('n', 'UqW', '', true, 'ipH+H+U+H+q+H-W-nip+.');
        Cell('n', 'UqS', '', true, 'ipH+H+U+H+q+rS+nip+.');
        Cell('n', 'Uqq', '', true, 'ipH+H+U+H+q+H+q+nip+.');
        Cell('n', 'Uoo', '', true, 'ipH+H+U+H+oip+H+oip+nip+.');
        Cell('n', 'Uoo', 'H', false, 'ipHHUHoipH!B');
        Cell('n', 'UoU', '', true, 'ipH+H+U+H+oip+H+U+nip+.');
        Cell('n', 'UoU', 'H', false, 'ipHHUHoipH!B');
        Cell('n', 'UoX', '', true, 'ipH+H+U+H+oip+H-X-nip+.');
        Cell('n', 'UoW', '', true, 'ipH+H+U+H+oip+H-W-nip+.');
        Cell('n', 'UoS', '', true, 'ipH+H+U+H+oip+rS+nip+.');
        Cell('n', 'Uoq', '', true, 'ipH+H+U+H+oip+H+q+nip+.');
        Cell('n', 'UUo', '', true, 'ipH+H+U+H+U+H+oip+nip+.');
        Cell('n', 'UUo', 'H', false, 'ipHHUHUH!B');
        Cell('n', 'UUU', '', true, 'ipH+H+U+H+U+H+U+nip+.');
        Cell('n', 'UUU', 'H', false, 'ipHHUHUH!B');
        Cell('n', 'UUX', '', true, 'ipH+H+U+H+U+H-X-nip+.');
        Cell('n', 'UUW', '', true, 'ipH+H+U+H+U+H-W-nip+.');
        Cell('n', 'UUS', '', true, 'ipH+H+U+H+U+rS+nip+.');
        Cell('n', 'UUq', '', true, 'ipH+H+U+H+U+H+q+nip+.');
        Cell('n', 'X1o', '', true, 'ipH+H-X-1+H+oip+nip+.');
        Cell('n', 'X1o', 'H', false, 'ipHHX1H!B');
        Cell('n', 'X1U', '', true, 'ipH+H-X-1+H+U+nip+.');
        Cell('n', 'X1U', 'H', false, 'ipHHX1H!B');
        Cell('n', 'X1X', '', true, 'ipH+H-X-1+H-X-nip+.');
        Cell('n', 'X1W', '', true, 'ipH+H-X-1+H-W-nip+.');
        Cell('n', 'X1S', '', true, 'ipH+H-X-1+rS+nip+.');
        Cell('n', 'X1q', '', true, 'ipH+H-X-1+H+q+nip+.');
        Cell('n', 'X0o', '', true, 'ipH+H-X-0-H-oip+nip+.');
        Cell('n', 'X0o', 'H', false, 'ipHHX0H!B');
        Cell('n', 'X0U', '', true, 'ipH+H-X-0-H-U-nip+.');
        Cell('n', 'X0U', 'H', false, 'ipHHX0H!B');
        Cell('n', 'X0X', '', true, 'ipH+H-X-0-H-X-nip+.');
        Cell('n', 'X0W', '', true, 'ipH+H-X-0-H-W-nip+.');
        Cell('n', 'X0S', '', true, 'ipH+H-X-0-rS-nip+.');
        Cell('n', 'X0q', '', true, 'ipH+H-X-0-H+q+nip+.');
        Cell('n', 'W1o', '', true, 'ipH+H-W-1+H+oip+nip+.');
        Cell('n', 'W1o', 'H', false, 'ipHHW1H!B');
        Cell('n', 'W1U', '', true, 'ipH+H-W-1+H+U+nip+.');
        Cell('n', 'W1U', 'H', false, 'ipHHW1H!B');
        Cell('n', 'W1X', '', true, 'ipH+H-W-1+H-X-nip+.');
        Cell('n', 'W1W', '', true, 'ipH+H-W-1+H-W-nip+.');
        Cell('n', 'W1S', '', true, 'ipH+H-W-1+rS+nip+.');
        Cell('n', 'W1q', '', true, 'ipH+H-W-1+H+q+nip+.');
        Cell('n', 'W0o', '', true, 'ipH+H-W-0-H-oip+nip+.');
        Cell('n', 'W0o', 'H', false, 'ipHHW0H!B');
        Cell('n', 'W0U', '', true, 'ipH+H-W-0-H-U-nip+.');
        Cell('n', 'W0U', 'H', false, 'ipHHW0H!B');
        Cell('n', 'W0X', '', true, 'ipH+H-W-0-H-X-nip+.');
        Cell('n', 'W0W', '', true, 'ipH+H-W-0-H-W-nip+.');
        Cell('n', 'W0S', '', true, 'ipH+H-W-0-rS-nip+.');
        Cell('n', 'W0q', '', true, 'ipH+H-W-0-H+q+nip+.');
        Cell('n', 'S1o', '', true, 'ipH+rS+1+H+oip+nip+.');
        Cell('n', 'S1o', 'H', false, 'ipHrS1H!B');
        Cell('n', 'S1U', '', true, 'ipH+rS+1+H+U+nip+.');
        Cell('n', 'S1U', 'H', false, 'ipHrS1H!B');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Handed3_n_8()
    begin
        Cell('n', 'S1X', '', true, 'ipH+rS+1+H-X-nip+.');
        Cell('n', 'S1W', '', true, 'ipH+rS+1+H-W-nip+.');
        Cell('n', 'S1S', '', true, 'ipH+rS+1+!Rip+');
        Cell('n', 'S1q', '', true, 'ipH+rS+1+H+q+nip+.');
        Cell('n', 'S0o', '', true, 'ipH+rS+0-H-oip+nip+.');
        Cell('n', 'S0o', 'H', false, 'ipHrS0H!B');
        Cell('n', 'S0U', '', true, 'ipH+rS+0-H-U-nip+.');
        Cell('n', 'S0U', 'H', false, 'ipHrS0H!B');
        Cell('n', 'S0X', '', true, 'ipH+rS+0-H-X-nip+.');
        Cell('n', 'S0W', '', true, 'ipH+rS+0-H-W-nip+.');
        Cell('n', 'S0S', '', true, 'ipH+rS+0-!Rip+');
        Cell('n', 'S0q', '', true, 'ipH+rS+0-H+q+nip+.');
        Cell('n', 'q1o', '', true, 'ipH+H+q+1+H+oip+nip+.');
        Cell('n', 'q1o', 'H', false, 'ipHHq1H!B');
        Cell('n', 'q1U', '', true, 'ipH+H+q+1+H+U+nip+.');
        Cell('n', 'q1U', 'H', false, 'ipHHq1H!B');
        Cell('n', 'q1X', '', true, 'ipH+H+q+1+H-X-nip+.');
        Cell('n', 'q1W', '', true, 'ipH+H+q+1+H-W-nip+.');
        Cell('n', 'q1S', '', true, 'ipH+H+q+1+rS+nip+.');
        Cell('n', 'q1q', '', true, 'ipH+H+q+1+H+q+nip+.');
        Cell('n', 'q0o', '', true, 'ipH+H+q+0-H-oip+nip+.');
        Cell('n', 'q0o', 'H', false, 'ipHHq0H!B');
        Cell('n', 'q0U', '', true, 'ipH+H+q+0-H-U-nip+.');
        Cell('n', 'q0U', 'H', false, 'ipHHq0H!B');
        Cell('n', 'q0X', '', true, 'ipH+H+q+0-H-X-nip+.');
        Cell('n', 'q0W', '', true, 'ipH+H+q+0-H-W-nip+.');
        Cell('n', 'q0S', '', true, 'ipH+H+q+0-rS-nip+.');
        Cell('n', 'q0q', '', true, 'ipH+H+q+0-H+q+nip+.');
        Cell('n', 'o1o', '', true, 'ipH+H+oip+1+H+oip+nip+.');
        Cell('n', 'o1o', 'H', false, 'ipHHoip1H!B');
        Cell('n', 'o1U', '', true, 'ipH+H+oip+1+H+U+nip+.');
        Cell('n', 'o1U', 'H', false, 'ipHHoip1H!B');
        Cell('n', 'o1X', '', true, 'ipH+H+oip+1+H-X-nip+.');
        Cell('n', 'o1W', '', true, 'ipH+H+oip+1+H-W-nip+.');
        Cell('n', 'o1S', '', true, 'ipH+H+oip+1+rS+nip+.');
        Cell('n', 'o1q', '', true, 'ipH+H+oip+1+H+q+nip+.');
        Cell('n', 'o0o', '', true, 'ipH+H+oip+0-H-oip+nip+.');
        Cell('n', 'o0o', 'H', false, 'ipHHoip0H!B');
        Cell('n', 'o0U', '', true, 'ipH+H+oip+0-H-U-nip+.');
        Cell('n', 'o0U', 'H', false, 'ipHHoip0H!B');
        Cell('n', 'o0X', '', true, 'ipH+H+oip+0-H-X-nip+.');
        Cell('n', 'o0W', '', true, 'ipH+H+oip+0-H-W-nip+.');
        Cell('n', 'o0S', '', true, 'ipH+H+oip+0-rS-nip+.');
        Cell('n', 'o0q', '', true, 'ipH+H+oip+0-H+q+nip+.');
        Cell('n', 'U1o', '', true, 'ipH+H+U+1+H+oip+nip+.');
        Cell('n', 'U1o', 'H', false, 'ipHHU1H!B');
        Cell('n', 'U1U', '', true, 'ipH+H+U+1+H+U+nip+.');
        Cell('n', 'U1U', 'H', false, 'ipHHU1H!B');
        Cell('n', 'U1X', '', true, 'ipH+H+U+1+H-X-nip+.');
        Cell('n', 'U1W', '', true, 'ipH+H+U+1+H-W-nip+.');
        Cell('n', 'U1S', '', true, 'ipH+H+U+1+rS+nip+.');
        Cell('n', 'U1q', '', true, 'ipH+H+U+1+H+q+nip+.');
        Cell('n', 'U0o', '', true, 'ipH+H+U+0-H-oip+nip+.');
        Cell('n', 'U0o', 'H', false, 'ipHHU0H!B');
        Cell('n', 'U0U', '', true, 'ipH+H+U+0-H-U-nip+.');
        Cell('n', 'U0U', 'H', false, 'ipHHU0H!B');
        Cell('n', 'U0X', '', true, 'ipH+H+U+0-H-X-nip+.');
        Cell('n', 'U0W', '', true, 'ipH+H+U+0-H-W-nip+.');
        Cell('n', 'U0S', '', true, 'ipH+H+U+0-rS-nip+.');
        Cell('n', 'U0q', '', true, 'ipH+H+U+0-H+q+nip+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Handed3_f_1()
    begin
        Cell('f', '1Xo', '', true, 'ipH-1+H-X-H-oip+fip+.');
        Cell('f', '1Xo', 'H', false, 'ipH1HXHwof.');
        Cell('f', '1XU', '', true, 'ipH-1+H-X-H-U-fip+.');
        Cell('f', '1XU', 'H', false, 'ipH1HXHwUf.');
        Cell('f', '1XX', '', true, 'ipH-1+H-X-H-X-fip+.');
        Cell('f', '1XW', '', true, 'ipH-1+H-X-H-W-fip+.');
        Cell('f', '1XS', '', true, 'ipH-1+H-X-rS-fip+.');
        Cell('f', '1Xq', '', true, 'ipH-1+H-X-H+q+fip+.');
        Cell('f', '1Wo', '', true, 'ipH-1+H-W-H-oip+fip+.');
        Cell('f', '1Wo', 'H', false, 'ipH1HWHwof.');
        Cell('f', '1WU', '', true, 'ipH-1+H-W-H-U-fip+.');
        Cell('f', '1WU', 'H', false, 'ipH1HWHwUf.');
        Cell('f', '1WX', '', true, 'ipH-1+H-W-H-X-fip+.');
        Cell('f', '1WW', '', true, 'ipH-1+H-W-H-W-fip+.');
        Cell('f', '1WS', '', true, 'ipH-1+H-W-rS-fip+.');
        Cell('f', '1Wq', '', true, 'ipH-1+H-W-H+q+fip+.');
        Cell('f', '1So', '', true, 'ipH-1+rS+H+oip+fip+.');
        Cell('f', '1So', 'H', false, 'ipH1rSH!B');
        Cell('f', '1SU', '', true, 'ipH-1+rS+H+U+fip+.');
        Cell('f', '1SU', 'H', false, 'ipH1rSH!B');
        Cell('f', '1SX', '', true, 'ipH-1+rS+H-X-fip+.');
        Cell('f', '1SW', '', true, 'ipH-1+rS+H-W-fip+.');
        Cell('f', '1SS', '', true, 'ipH-1+rS+!Rip+');
        Cell('f', '1Sq', '', true, 'ipH-1+rS+H+q+fip+.');
        Cell('f', '1qo', '', true, 'ipH-1+H+q+H+oip+fip+.');
        Cell('f', '1qo', 'H', false, 'ipH1HqH!B');
        Cell('f', '1qU', '', true, 'ipH-1+H+q+H+U+fip+.');
        Cell('f', '1qU', 'H', false, 'ipH1HqH!B');
        Cell('f', '1qX', '', true, 'ipH-1+H+q+H-X-fip+.');
        Cell('f', '1qW', '', true, 'ipH-1+H+q+H-W-fip+.');
        Cell('f', '1qS', '', true, 'ipH-1+H+q+rS+fip+.');
        Cell('f', '1qq', '', true, 'ipH-1+H+q+H+q+fip+.');
        Cell('f', '1oo', '', true, 'ipH-1+H+oip+H+oip+fip+.');
        Cell('f', '1oo', 'H', false, 'ipH1HoipH!B');
        Cell('f', '1oU', '', true, 'ipH-1+H+oip+H+U+fip+.');
        Cell('f', '1oU', 'H', false, 'ipH1HoipH!B');
        Cell('f', '1oX', '', true, 'ipH-1+H+oip+H-X-fip+.');
        Cell('f', '1oW', '', true, 'ipH-1+H+oip+H-W-fip+.');
        Cell('f', '1oS', '', true, 'ipH-1+H+oip+rS+fip+.');
        Cell('f', '1oq', '', true, 'ipH-1+H+oip+H+q+fip+.');
        Cell('f', '1Uo', '', true, 'ipH-1+H+U+H+oip+fip+.');
        Cell('f', '1Uo', 'H', false, 'ipH1HUH!B');
        Cell('f', '1UU', '', true, 'ipH-1+H+U+H+U+fip+.');
        Cell('f', '1UU', 'H', false, 'ipH1HUH!B');
        Cell('f', '1UX', '', true, 'ipH-1+H+U+H-X-fip+.');
        Cell('f', '1UW', '', true, 'ipH-1+H+U+H-W-fip+.');
        Cell('f', '1US', '', true, 'ipH-1+H+U+rS+fip+.');
        Cell('f', '1Uq', '', true, 'ipH-1+H+U+H+q+fip+.');
        Cell('f', '0Xo', '', true, 'ipH-0-H-X-H-oip+fip+.');
        Cell('f', '0Xo', 'H', false, 'ipH0HXHwof.');
        Cell('f', '0XU', '', true, 'ipH-0-H-X-H-U-fip+.');
        Cell('f', '0XU', 'H', false, 'ipH0HXHwUf.');
        Cell('f', '0XX', '', true, 'ipH-0-H-X-H-X-fip+.');
        Cell('f', '0XW', '', true, 'ipH-0-H-X-H-W-fip+.');
        Cell('f', '0XS', '', true, 'ipH-0-H-X-rS-fip+.');
        Cell('f', '0Xq', '', true, 'ipH-0-H-X-H+q+fip+.');
        Cell('f', '0Wo', '', true, 'ipH-0-H-W-H-oip+fip+.');
        Cell('f', '0Wo', 'H', false, 'ipH0HWHwof.');
        Cell('f', '0WU', '', true, 'ipH-0-H-W-H-U-fip+.');
        Cell('f', '0WU', 'H', false, 'ipH0HWHwUf.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Handed3_f_2()
    begin
        Cell('f', '0WX', '', true, 'ipH-0-H-W-H-X-fip+.');
        Cell('f', '0WW', '', true, 'ipH-0-H-W-H-W-fip+.');
        Cell('f', '0WS', '', true, 'ipH-0-H-W-rS-fip+.');
        Cell('f', '0Wq', '', true, 'ipH-0-H-W-H+q+fip+.');
        Cell('f', '0So', '', true, 'ipH-0-rS-H-oip+fip+.');
        Cell('f', '0So', 'H', false, 'ipH0rSHwof.');
        Cell('f', '0SU', '', true, 'ipH-0-rS-H-U-fip+.');
        Cell('f', '0SU', 'H', false, 'ipH0rSHwUf.');
        Cell('f', '0SX', '', true, 'ipH-0-rS-H-X-fip+.');
        Cell('f', '0SW', '', true, 'ipH-0-rS-H-W-fip+.');
        Cell('f', '0SS', '', true, 'ipH-0-rS-!Rip+');
        Cell('f', '0Sq', '', true, 'ipH-0-rS-H+q+fip+.');
        Cell('f', '0qo', '', true, 'ipH-0-H+q+H+oip+fip+.');
        Cell('f', '0qo', 'H', false, 'ipH0HqH!B');
        Cell('f', '0qU', '', true, 'ipH-0-H+q+H+U+fip+.');
        Cell('f', '0qU', 'H', false, 'ipH0HqH!B');
        Cell('f', '0qX', '', true, 'ipH-0-H+q+H-X-fip+.');
        Cell('f', '0qW', '', true, 'ipH-0-H+q+H-W-fip+.');
        Cell('f', '0qS', '', true, 'ipH-0-H+q+rS+fip+.');
        Cell('f', '0qq', '', true, 'ipH-0-H+q+H+q+fip+.');
        Cell('f', '0oo', '', true, 'ipH-0-H-oip+H+oip+fip+.');
        Cell('f', '0oo', 'H', false, 'ipH0HoipH!B');
        Cell('f', '0oU', '', true, 'ipH-0-H-oip+H+U+fip+.');
        Cell('f', '0oU', 'H', false, 'ipH0HoipH!B');
        Cell('f', '0oX', '', true, 'ipH-0-H-oip+H-X-fip+.');
        Cell('f', '0oW', '', true, 'ipH-0-H-oip+H-W-fip+.');
        Cell('f', '0oS', '', true, 'ipH-0-H-oip+rS+fip+.');
        Cell('f', '0oq', '', true, 'ipH-0-H-oip+H+q+fip+.');
        Cell('f', '0Uo', '', true, 'ipH-0-H-U-H-oip+fip+.');
        Cell('f', '0Uo', 'H', false, 'ipH0HUHwof.');
        Cell('f', '0UU', '', true, 'ipH-0-H-U-H-U-fip+.');
        Cell('f', '0UU', 'H', false, 'ipH0HUHwUf.');
        Cell('f', '0UX', '', true, 'ipH-0-H-U-H-X-fip+.');
        Cell('f', '0UW', '', true, 'ipH-0-H-U-H-W-fip+.');
        Cell('f', '0US', '', true, 'ipH-0-H-U-rS-fip+.');
        Cell('f', '0Uq', '', true, 'ipH-0-H-U-H+q+fip+.');
        Cell('f', 'XXo', '', true, 'ipH-H-X-H-X-H-oip+fip+.');
        Cell('f', 'XXo', 'H', false, 'ipHHXHXHwof.');
        Cell('f', 'XXU', '', true, 'ipH-H-X-H-X-H-U-fip+.');
        Cell('f', 'XXU', 'H', false, 'ipHHXHXHwUf.');
        Cell('f', 'XXX', '', true, 'ipH-H-X-H-X-H-X-fip+.');
        Cell('f', 'XXW', '', true, 'ipH-H-X-H-X-H-W-fip+.');
        Cell('f', 'XXS', '', true, 'ipH-H-X-H-X-rS-fip+.');
        Cell('f', 'XXq', '', true, 'ipH-H-X-H-X-H+q+fip+.');
        Cell('f', 'XWo', '', true, 'ipH-H-X-H-W-H-oip+fip+.');
        Cell('f', 'XWo', 'H', false, 'ipHHXHWHwof.');
        Cell('f', 'XWU', '', true, 'ipH-H-X-H-W-H-U-fip+.');
        Cell('f', 'XWU', 'H', false, 'ipHHXHWHwUf.');
        Cell('f', 'XWX', '', true, 'ipH-H-X-H-W-H-X-fip+.');
        Cell('f', 'XWW', '', true, 'ipH-H-X-H-W-H-W-fip+.');
        Cell('f', 'XWS', '', true, 'ipH-H-X-H-W-rS-fip+.');
        Cell('f', 'XWq', '', true, 'ipH-H-X-H-W-H+q+fip+.');
        Cell('f', 'XSo', '', true, 'ipH-H-X-rS-H-oip+fip+.');
        Cell('f', 'XSo', 'H', false, 'ipHHXrSHwof.');
        Cell('f', 'XSU', '', true, 'ipH-H-X-rS-H-U-fip+.');
        Cell('f', 'XSU', 'H', false, 'ipHHXrSHwUf.');
        Cell('f', 'XSX', '', true, 'ipH-H-X-rS-H-X-fip+.');
        Cell('f', 'XSW', '', true, 'ipH-H-X-rS-H-W-fip+.');
        Cell('f', 'XSS', '', true, 'ipH-H-X-rS-!Rip+');
        Cell('f', 'XSq', '', true, 'ipH-H-X-rS-H+q+fip+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Handed3_f_3()
    begin
        Cell('f', 'Xqo', '', true, 'ipH-H-X-H+q+H+oip+fip+.');
        Cell('f', 'Xqo', 'H', false, 'ipHHXHqH!B');
        Cell('f', 'XqU', '', true, 'ipH-H-X-H+q+H+U+fip+.');
        Cell('f', 'XqU', 'H', false, 'ipHHXHqH!B');
        Cell('f', 'XqX', '', true, 'ipH-H-X-H+q+H-X-fip+.');
        Cell('f', 'XqW', '', true, 'ipH-H-X-H+q+H-W-fip+.');
        Cell('f', 'XqS', '', true, 'ipH-H-X-H+q+rS+fip+.');
        Cell('f', 'Xqq', '', true, 'ipH-H-X-H+q+H+q+fip+.');
        Cell('f', 'Xoo', '', true, 'ipH-H-X-H-oip+H+oip+fip+.');
        Cell('f', 'Xoo', 'H', false, 'ipHHXHoipH!B');
        Cell('f', 'XoU', '', true, 'ipH-H-X-H-oip+H+U+fip+.');
        Cell('f', 'XoU', 'H', false, 'ipHHXHoipH!B');
        Cell('f', 'XoX', '', true, 'ipH-H-X-H-oip+H-X-fip+.');
        Cell('f', 'XoW', '', true, 'ipH-H-X-H-oip+H-W-fip+.');
        Cell('f', 'XoS', '', true, 'ipH-H-X-H-oip+rS+fip+.');
        Cell('f', 'Xoq', '', true, 'ipH-H-X-H-oip+H+q+fip+.');
        Cell('f', 'XUo', '', true, 'ipH-H-X-H-U-H-oip+fip+.');
        Cell('f', 'XUo', 'H', false, 'ipHHXHUHwof.');
        Cell('f', 'XUU', '', true, 'ipH-H-X-H-U-H-U-fip+.');
        Cell('f', 'XUU', 'H', false, 'ipHHXHUHwUf.');
        Cell('f', 'XUX', '', true, 'ipH-H-X-H-U-H-X-fip+.');
        Cell('f', 'XUW', '', true, 'ipH-H-X-H-U-H-W-fip+.');
        Cell('f', 'XUS', '', true, 'ipH-H-X-H-U-rS-fip+.');
        Cell('f', 'XUq', '', true, 'ipH-H-X-H-U-H+q+fip+.');
        Cell('f', 'WXo', '', true, 'ipH-H-W-H-X-H-oip+fip+.');
        Cell('f', 'WXo', 'H', false, 'ipHHWHXHwof.');
        Cell('f', 'WXU', '', true, 'ipH-H-W-H-X-H-U-fip+.');
        Cell('f', 'WXU', 'H', false, 'ipHHWHXHwUf.');
        Cell('f', 'WXX', '', true, 'ipH-H-W-H-X-H-X-fip+.');
        Cell('f', 'WXW', '', true, 'ipH-H-W-H-X-H-W-fip+.');
        Cell('f', 'WXS', '', true, 'ipH-H-W-H-X-rS-fip+.');
        Cell('f', 'WXq', '', true, 'ipH-H-W-H-X-H+q+fip+.');
        Cell('f', 'WWo', '', true, 'ipH-H-W-H-W-H-oip+fip+.');
        Cell('f', 'WWo', 'H', false, 'ipHHWHWHwof.');
        Cell('f', 'WWU', '', true, 'ipH-H-W-H-W-H-U-fip+.');
        Cell('f', 'WWU', 'H', false, 'ipHHWHWHwUf.');
        Cell('f', 'WWX', '', true, 'ipH-H-W-H-W-H-X-fip+.');
        Cell('f', 'WWW', '', true, 'ipH-H-W-H-W-H-W-fip+.');
        Cell('f', 'WWS', '', true, 'ipH-H-W-H-W-rS-fip+.');
        Cell('f', 'WWq', '', true, 'ipH-H-W-H-W-H+q+fip+.');
        Cell('f', 'WSo', '', true, 'ipH-H-W-rS-H-oip+fip+.');
        Cell('f', 'WSo', 'H', false, 'ipHHWrSHwof.');
        Cell('f', 'WSU', '', true, 'ipH-H-W-rS-H-U-fip+.');
        Cell('f', 'WSU', 'H', false, 'ipHHWrSHwUf.');
        Cell('f', 'WSX', '', true, 'ipH-H-W-rS-H-X-fip+.');
        Cell('f', 'WSW', '', true, 'ipH-H-W-rS-H-W-fip+.');
        Cell('f', 'WSS', '', true, 'ipH-H-W-rS-!Rip+');
        Cell('f', 'WSq', '', true, 'ipH-H-W-rS-H+q+fip+.');
        Cell('f', 'Wqo', '', true, 'ipH-H-W-H+q+H+oip+fip+.');
        Cell('f', 'Wqo', 'H', false, 'ipHHWHqH!B');
        Cell('f', 'WqU', '', true, 'ipH-H-W-H+q+H+U+fip+.');
        Cell('f', 'WqU', 'H', false, 'ipHHWHqH!B');
        Cell('f', 'WqX', '', true, 'ipH-H-W-H+q+H-X-fip+.');
        Cell('f', 'WqW', '', true, 'ipH-H-W-H+q+H-W-fip+.');
        Cell('f', 'WqS', '', true, 'ipH-H-W-H+q+rS+fip+.');
        Cell('f', 'Wqq', '', true, 'ipH-H-W-H+q+H+q+fip+.');
        Cell('f', 'Woo', '', true, 'ipH-H-W-H-oip+H+oip+fip+.');
        Cell('f', 'Woo', 'H', false, 'ipHHWHoipH!B');
        Cell('f', 'WoU', '', true, 'ipH-H-W-H-oip+H+U+fip+.');
        Cell('f', 'WoU', 'H', false, 'ipHHWHoipH!B');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Handed3_f_4()
    begin
        Cell('f', 'WoX', '', true, 'ipH-H-W-H-oip+H-X-fip+.');
        Cell('f', 'WoW', '', true, 'ipH-H-W-H-oip+H-W-fip+.');
        Cell('f', 'WoS', '', true, 'ipH-H-W-H-oip+rS+fip+.');
        Cell('f', 'Woq', '', true, 'ipH-H-W-H-oip+H+q+fip+.');
        Cell('f', 'WUo', '', true, 'ipH-H-W-H-U-H-oip+fip+.');
        Cell('f', 'WUo', 'H', false, 'ipHHWHUHwof.');
        Cell('f', 'WUU', '', true, 'ipH-H-W-H-U-H-U-fip+.');
        Cell('f', 'WUU', 'H', false, 'ipHHWHUHwUf.');
        Cell('f', 'WUX', '', true, 'ipH-H-W-H-U-H-X-fip+.');
        Cell('f', 'WUW', '', true, 'ipH-H-W-H-U-H-W-fip+.');
        Cell('f', 'WUS', '', true, 'ipH-H-W-H-U-rS-fip+.');
        Cell('f', 'WUq', '', true, 'ipH-H-W-H-U-H+q+fip+.');
        Cell('f', 'SXo', '', true, 'ipH-rS-H-X-H-oip+fip+.');
        Cell('f', 'SXo', 'H', false, 'ipHrSHXHwof.');
        Cell('f', 'SXU', '', true, 'ipH-rS-H-X-H-U-fip+.');
        Cell('f', 'SXU', 'H', false, 'ipHrSHXHwUf.');
        Cell('f', 'SXX', '', true, 'ipH-rS-H-X-H-X-fip+.');
        Cell('f', 'SXW', '', true, 'ipH-rS-H-X-H-W-fip+.');
        Cell('f', 'SXS', '', true, 'ipH-rS-H-X-!Rip+');
        Cell('f', 'SXq', '', true, 'ipH-rS-H-X-H+q+fip+.');
        Cell('f', 'SWo', '', true, 'ipH-rS-H-W-H-oip+fip+.');
        Cell('f', 'SWo', 'H', false, 'ipHrSHWHwof.');
        Cell('f', 'SWU', '', true, 'ipH-rS-H-W-H-U-fip+.');
        Cell('f', 'SWU', 'H', false, 'ipHrSHWHwUf.');
        Cell('f', 'SWX', '', true, 'ipH-rS-H-W-H-X-fip+.');
        Cell('f', 'SWW', '', true, 'ipH-rS-H-W-H-W-fip+.');
        Cell('f', 'SWS', '', true, 'ipH-rS-H-W-!Rip+');
        Cell('f', 'SWq', '', true, 'ipH-rS-H-W-H+q+fip+.');
        Cell('f', 'SSo', '', true, 'ipH-rS-!Rip+');
        Cell('f', 'SSo', 'H', false, 'ipHrS!R');
        Cell('f', 'SSU', '', true, 'ipH-rS-!Rip+');
        Cell('f', 'SSU', 'H', false, 'ipHrS!R');
        Cell('f', 'SSX', '', true, 'ipH-rS-!Rip+');
        Cell('f', 'SSW', '', true, 'ipH-rS-!Rip+');
        Cell('f', 'SSS', '', true, 'ipH-rS-!Rip+');
        Cell('f', 'SSq', '', true, 'ipH-rS-!Rip+');
        Cell('f', 'Sqo', '', true, 'ipH-rS-H+q+H+oip+fip+.');
        Cell('f', 'Sqo', 'H', false, 'ipHrSHqH!B');
        Cell('f', 'SqU', '', true, 'ipH-rS-H+q+H+U+fip+.');
        Cell('f', 'SqU', 'H', false, 'ipHrSHqH!B');
        Cell('f', 'SqX', '', true, 'ipH-rS-H+q+H-X-fip+.');
        Cell('f', 'SqW', '', true, 'ipH-rS-H+q+H-W-fip+.');
        Cell('f', 'SqS', '', true, 'ipH-rS-H+q+!Rip+');
        Cell('f', 'Sqq', '', true, 'ipH-rS-H+q+H+q+fip+.');
        Cell('f', 'Soo', '', true, 'ipH-rS-H-oip+H+oip+fip+.');
        Cell('f', 'Soo', 'H', false, 'ipHrSHoipH!B');
        Cell('f', 'SoU', '', true, 'ipH-rS-H-oip+H+U+fip+.');
        Cell('f', 'SoU', 'H', false, 'ipHrSHoipH!B');
        Cell('f', 'SoX', '', true, 'ipH-rS-H-oip+H-X-fip+.');
        Cell('f', 'SoW', '', true, 'ipH-rS-H-oip+H-W-fip+.');
        Cell('f', 'SoS', '', true, 'ipH-rS-H-oip+rS+fip+.');
        Cell('f', 'Soq', '', true, 'ipH-rS-H-oip+H+q+fip+.');
        Cell('f', 'SUo', '', true, 'ipH-rS-H-U-H-oip+fip+.');
        Cell('f', 'SUo', 'H', false, 'ipHrSHUHwof.');
        Cell('f', 'SUU', '', true, 'ipH-rS-H-U-H-U-fip+.');
        Cell('f', 'SUU', 'H', false, 'ipHrSHUHwUf.');
        Cell('f', 'SUX', '', true, 'ipH-rS-H-U-H-X-fip+.');
        Cell('f', 'SUW', '', true, 'ipH-rS-H-U-H-W-fip+.');
        Cell('f', 'SUS', '', true, 'ipH-rS-H-U-!Rip+');
        Cell('f', 'SUq', '', true, 'ipH-rS-H-U-H+q+fip+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Handed3_f_5()
    begin
        Cell('f', 'qXo', '', true, 'ipH-H+q+H-X-H-oip+fip+.');
        Cell('f', 'qXo', 'H', false, 'ipHHqHXHwof.');
        Cell('f', 'qXU', '', true, 'ipH-H+q+H-X-H-U-fip+.');
        Cell('f', 'qXU', 'H', false, 'ipHHqHXHwUf.');
        Cell('f', 'qXX', '', true, 'ipH-H+q+H-X-H-X-fip+.');
        Cell('f', 'qXW', '', true, 'ipH-H+q+H-X-H-W-fip+.');
        Cell('f', 'qXS', '', true, 'ipH-H+q+H-X-rS-fip+.');
        Cell('f', 'qXq', '', true, 'ipH-H+q+H-X-H+q+fip+.');
        Cell('f', 'qWo', '', true, 'ipH-H+q+H-W-H-oip+fip+.');
        Cell('f', 'qWo', 'H', false, 'ipHHqHWHwof.');
        Cell('f', 'qWU', '', true, 'ipH-H+q+H-W-H-U-fip+.');
        Cell('f', 'qWU', 'H', false, 'ipHHqHWHwUf.');
        Cell('f', 'qWX', '', true, 'ipH-H+q+H-W-H-X-fip+.');
        Cell('f', 'qWW', '', true, 'ipH-H+q+H-W-H-W-fip+.');
        Cell('f', 'qWS', '', true, 'ipH-H+q+H-W-rS-fip+.');
        Cell('f', 'qWq', '', true, 'ipH-H+q+H-W-H+q+fip+.');
        Cell('f', 'qSo', '', true, 'ipH-H+q+rS+H+oip+fip+.');
        Cell('f', 'qSo', 'H', false, 'ipHHqrSH!B');
        Cell('f', 'qSU', '', true, 'ipH-H+q+rS+H+U+fip+.');
        Cell('f', 'qSU', 'H', false, 'ipHHqrSH!B');
        Cell('f', 'qSX', '', true, 'ipH-H+q+rS+H-X-fip+.');
        Cell('f', 'qSW', '', true, 'ipH-H+q+rS+H-W-fip+.');
        Cell('f', 'qSS', '', true, 'ipH-H+q+rS+!Rip+');
        Cell('f', 'qSq', '', true, 'ipH-H+q+rS+H+q+fip+.');
        Cell('f', 'qqo', '', true, 'ipH-H+q+H+q+H+oip+fip+.');
        Cell('f', 'qqo', 'H', false, 'ipHHqHqH!B');
        Cell('f', 'qqU', '', true, 'ipH-H+q+H+q+H+U+fip+.');
        Cell('f', 'qqU', 'H', false, 'ipHHqHqH!B');
        Cell('f', 'qqX', '', true, 'ipH-H+q+H+q+H-X-fip+.');
        Cell('f', 'qqW', '', true, 'ipH-H+q+H+q+H-W-fip+.');
        Cell('f', 'qqS', '', true, 'ipH-H+q+H+q+rS+fip+.');
        Cell('f', 'qqq', '', true, 'ipH-H+q+H+q+H+q+fip+.');
        Cell('f', 'qoo', '', true, 'ipH-H+q+H+oip+H+oip+fip+.');
        Cell('f', 'qoo', 'H', false, 'ipHHqHoipH!B');
        Cell('f', 'qoU', '', true, 'ipH-H+q+H+oip+H+U+fip+.');
        Cell('f', 'qoU', 'H', false, 'ipHHqHoipH!B');
        Cell('f', 'qoX', '', true, 'ipH-H+q+H+oip+H-X-fip+.');
        Cell('f', 'qoW', '', true, 'ipH-H+q+H+oip+H-W-fip+.');
        Cell('f', 'qoS', '', true, 'ipH-H+q+H+oip+rS+fip+.');
        Cell('f', 'qoq', '', true, 'ipH-H+q+H+oip+H+q+fip+.');
        Cell('f', 'qUo', '', true, 'ipH-H+q+H+U+H+oip+fip+.');
        Cell('f', 'qUo', 'H', false, 'ipHHqHUH!B');
        Cell('f', 'qUU', '', true, 'ipH-H+q+H+U+H+U+fip+.');
        Cell('f', 'qUU', 'H', false, 'ipHHqHUH!B');
        Cell('f', 'qUX', '', true, 'ipH-H+q+H+U+H-X-fip+.');
        Cell('f', 'qUW', '', true, 'ipH-H+q+H+U+H-W-fip+.');
        Cell('f', 'qUS', '', true, 'ipH-H+q+H+U+rS+fip+.');
        Cell('f', 'qUq', '', true, 'ipH-H+q+H+U+H+q+fip+.');
        Cell('f', 'oXo', '', true, 'ipH-H-oip+H-X-H-oip+fip+.');
        Cell('f', 'oXo', 'H', false, 'ipHHoipHXHwof.');
        Cell('f', 'oXU', '', true, 'ipH-H-oip+H-X-H-U-fip+.');
        Cell('f', 'oXU', 'H', false, 'ipHHoipHXHwUf.');
        Cell('f', 'oXX', '', true, 'ipH-H-oip+H-X-H-X-fip+.');
        Cell('f', 'oXW', '', true, 'ipH-H-oip+H-X-H-W-fip+.');
        Cell('f', 'oXS', '', true, 'ipH-H-oip+H-X-rS-fip+.');
        Cell('f', 'oXq', '', true, 'ipH-H-oip+H-X-H+q+fip+.');
        Cell('f', 'oWo', '', true, 'ipH-H-oip+H-W-H-oip+fip+.');
        Cell('f', 'oWo', 'H', false, 'ipHHoipHWHwof.');
        Cell('f', 'oWU', '', true, 'ipH-H-oip+H-W-H-U-fip+.');
        Cell('f', 'oWU', 'H', false, 'ipHHoipHWHwUf.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Handed3_f_6()
    begin
        Cell('f', 'oWX', '', true, 'ipH-H-oip+H-W-H-X-fip+.');
        Cell('f', 'oWW', '', true, 'ipH-H-oip+H-W-H-W-fip+.');
        Cell('f', 'oWS', '', true, 'ipH-H-oip+H-W-rS-fip+.');
        Cell('f', 'oWq', '', true, 'ipH-H-oip+H-W-H+q+fip+.');
        Cell('f', 'oSo', '', true, 'ipH-H-oip+rS+H+oip+fip+.');
        Cell('f', 'oSo', 'H', false, 'ipHHoiprSH!B');
        Cell('f', 'oSU', '', true, 'ipH-H-oip+rS+H+U+fip+.');
        Cell('f', 'oSU', 'H', false, 'ipHHoiprSH!B');
        Cell('f', 'oSX', '', true, 'ipH-H-oip+rS+H-X-fip+.');
        Cell('f', 'oSW', '', true, 'ipH-H-oip+rS+H-W-fip+.');
        Cell('f', 'oSS', '', true, 'ipH-H-oip+rS+!Rip+');
        Cell('f', 'oSq', '', true, 'ipH-H-oip+rS+H+q+fip+.');
        Cell('f', 'oqo', '', true, 'ipH-H-oip+H+q+H+oip+fip+.');
        Cell('f', 'oqo', 'H', false, 'ipHHoipHqH!B');
        Cell('f', 'oqU', '', true, 'ipH-H-oip+H+q+H+U+fip+.');
        Cell('f', 'oqU', 'H', false, 'ipHHoipHqH!B');
        Cell('f', 'oqX', '', true, 'ipH-H-oip+H+q+H-X-fip+.');
        Cell('f', 'oqW', '', true, 'ipH-H-oip+H+q+H-W-fip+.');
        Cell('f', 'oqS', '', true, 'ipH-H-oip+H+q+rS+fip+.');
        Cell('f', 'oqq', '', true, 'ipH-H-oip+H+q+H+q+fip+.');
        Cell('f', 'ooo', '', true, 'ipH-H-oip+H+oip+H+oip+fip+.');
        Cell('f', 'ooo', 'H', false, 'ipHHoipHoipH!B');
        Cell('f', 'ooU', '', true, 'ipH-H-oip+H+oip+H+U+fip+.');
        Cell('f', 'ooU', 'H', false, 'ipHHoipHoipH!B');
        Cell('f', 'ooX', '', true, 'ipH-H-oip+H+oip+H-X-fip+.');
        Cell('f', 'ooW', '', true, 'ipH-H-oip+H+oip+H-W-fip+.');
        Cell('f', 'ooS', '', true, 'ipH-H-oip+H+oip+rS+fip+.');
        Cell('f', 'ooq', '', true, 'ipH-H-oip+H+oip+H+q+fip+.');
        Cell('f', 'oUo', '', true, 'ipH-H-oip+H+U+H+oip+fip+.');
        Cell('f', 'oUo', 'H', false, 'ipHHoipHUH!B');
        Cell('f', 'oUU', '', true, 'ipH-H-oip+H+U+H+U+fip+.');
        Cell('f', 'oUU', 'H', false, 'ipHHoipHUH!B');
        Cell('f', 'oUX', '', true, 'ipH-H-oip+H+U+H-X-fip+.');
        Cell('f', 'oUW', '', true, 'ipH-H-oip+H+U+H-W-fip+.');
        Cell('f', 'oUS', '', true, 'ipH-H-oip+H+U+rS+fip+.');
        Cell('f', 'oUq', '', true, 'ipH-H-oip+H+U+H+q+fip+.');
        Cell('f', 'UXo', '', true, 'ipH-H-U-H-X-H-oip+fip+.');
        Cell('f', 'UXo', 'H', false, 'ipHHUHXHwof.');
        Cell('f', 'UXU', '', true, 'ipH-H-U-H-X-H-U-fip+.');
        Cell('f', 'UXU', 'H', false, 'ipHHUHXHwUf.');
        Cell('f', 'UXX', '', true, 'ipH-H-U-H-X-H-X-fip+.');
        Cell('f', 'UXW', '', true, 'ipH-H-U-H-X-H-W-fip+.');
        Cell('f', 'UXS', '', true, 'ipH-H-U-H-X-rS-fip+.');
        Cell('f', 'UXq', '', true, 'ipH-H-U-H-X-H+q+fip+.');
        Cell('f', 'UWo', '', true, 'ipH-H-U-H-W-H-oip+fip+.');
        Cell('f', 'UWo', 'H', false, 'ipHHUHWHwof.');
        Cell('f', 'UWU', '', true, 'ipH-H-U-H-W-H-U-fip+.');
        Cell('f', 'UWU', 'H', false, 'ipHHUHWHwUf.');
        Cell('f', 'UWX', '', true, 'ipH-H-U-H-W-H-X-fip+.');
        Cell('f', 'UWW', '', true, 'ipH-H-U-H-W-H-W-fip+.');
        Cell('f', 'UWS', '', true, 'ipH-H-U-H-W-rS-fip+.');
        Cell('f', 'UWq', '', true, 'ipH-H-U-H-W-H+q+fip+.');
        Cell('f', 'USo', '', true, 'ipH-H-U-rS-H-oip+fip+.');
        Cell('f', 'USo', 'H', false, 'ipHHUrSHwof.');
        Cell('f', 'USU', '', true, 'ipH-H-U-rS-H-U-fip+.');
        Cell('f', 'USU', 'H', false, 'ipHHUrSHwUf.');
        Cell('f', 'USX', '', true, 'ipH-H-U-rS-H-X-fip+.');
        Cell('f', 'USW', '', true, 'ipH-H-U-rS-H-W-fip+.');
        Cell('f', 'USS', '', true, 'ipH-H-U-rS-!Rip+');
        Cell('f', 'USq', '', true, 'ipH-H-U-rS-H+q+fip+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Handed3_f_7()
    begin
        Cell('f', 'Uqo', '', true, 'ipH-H-U-H+q+H+oip+fip+.');
        Cell('f', 'Uqo', 'H', false, 'ipHHUHqH!B');
        Cell('f', 'UqU', '', true, 'ipH-H-U-H+q+H+U+fip+.');
        Cell('f', 'UqU', 'H', false, 'ipHHUHqH!B');
        Cell('f', 'UqX', '', true, 'ipH-H-U-H+q+H-X-fip+.');
        Cell('f', 'UqW', '', true, 'ipH-H-U-H+q+H-W-fip+.');
        Cell('f', 'UqS', '', true, 'ipH-H-U-H+q+rS+fip+.');
        Cell('f', 'Uqq', '', true, 'ipH-H-U-H+q+H+q+fip+.');
        Cell('f', 'Uoo', '', true, 'ipH-H-U-H-oip+H+oip+fip+.');
        Cell('f', 'Uoo', 'H', false, 'ipHHUHoipH!B');
        Cell('f', 'UoU', '', true, 'ipH-H-U-H-oip+H+U+fip+.');
        Cell('f', 'UoU', 'H', false, 'ipHHUHoipH!B');
        Cell('f', 'UoX', '', true, 'ipH-H-U-H-oip+H-X-fip+.');
        Cell('f', 'UoW', '', true, 'ipH-H-U-H-oip+H-W-fip+.');
        Cell('f', 'UoS', '', true, 'ipH-H-U-H-oip+rS+fip+.');
        Cell('f', 'Uoq', '', true, 'ipH-H-U-H-oip+H+q+fip+.');
        Cell('f', 'UUo', '', true, 'ipH-H-U-H-U-H-oip+fip+.');
        Cell('f', 'UUo', 'H', false, 'ipHHUHUHwof.');
        Cell('f', 'UUU', '', true, 'ipH-H-U-H-U-H-U-fip+.');
        Cell('f', 'UUU', 'H', false, 'ipHHUHUHwUf.');
        Cell('f', 'UUX', '', true, 'ipH-H-U-H-U-H-X-fip+.');
        Cell('f', 'UUW', '', true, 'ipH-H-U-H-U-H-W-fip+.');
        Cell('f', 'UUS', '', true, 'ipH-H-U-H-U-rS-fip+.');
        Cell('f', 'UUq', '', true, 'ipH-H-U-H-U-H+q+fip+.');
        Cell('f', 'X1o', '', true, 'ipH-H-X-1+H+oip+fip+.');
        Cell('f', 'X1o', 'H', false, 'ipHHX1H!B');
        Cell('f', 'X1U', '', true, 'ipH-H-X-1+H+U+fip+.');
        Cell('f', 'X1U', 'H', false, 'ipHHX1H!B');
        Cell('f', 'X1X', '', true, 'ipH-H-X-1+H-X-fip+.');
        Cell('f', 'X1W', '', true, 'ipH-H-X-1+H-W-fip+.');
        Cell('f', 'X1S', '', true, 'ipH-H-X-1+rS+fip+.');
        Cell('f', 'X1q', '', true, 'ipH-H-X-1+H+q+fip+.');
        Cell('f', 'X0o', '', true, 'ipH-H-X-0-H-oip+fip+.');
        Cell('f', 'X0o', 'H', false, 'ipHHX0Hwof.');
        Cell('f', 'X0U', '', true, 'ipH-H-X-0-H-U-fip+.');
        Cell('f', 'X0U', 'H', false, 'ipHHX0HwUf.');
        Cell('f', 'X0X', '', true, 'ipH-H-X-0-H-X-fip+.');
        Cell('f', 'X0W', '', true, 'ipH-H-X-0-H-W-fip+.');
        Cell('f', 'X0S', '', true, 'ipH-H-X-0-rS-fip+.');
        Cell('f', 'X0q', '', true, 'ipH-H-X-0-H+q+fip+.');
        Cell('f', 'W1o', '', true, 'ipH-H-W-1+H+oip+fip+.');
        Cell('f', 'W1o', 'H', false, 'ipHHW1H!B');
        Cell('f', 'W1U', '', true, 'ipH-H-W-1+H+U+fip+.');
        Cell('f', 'W1U', 'H', false, 'ipHHW1H!B');
        Cell('f', 'W1X', '', true, 'ipH-H-W-1+H-X-fip+.');
        Cell('f', 'W1W', '', true, 'ipH-H-W-1+H-W-fip+.');
        Cell('f', 'W1S', '', true, 'ipH-H-W-1+rS+fip+.');
        Cell('f', 'W1q', '', true, 'ipH-H-W-1+H+q+fip+.');
        Cell('f', 'W0o', '', true, 'ipH-H-W-0-H-oip+fip+.');
        Cell('f', 'W0o', 'H', false, 'ipHHW0Hwof.');
        Cell('f', 'W0U', '', true, 'ipH-H-W-0-H-U-fip+.');
        Cell('f', 'W0U', 'H', false, 'ipHHW0HwUf.');
        Cell('f', 'W0X', '', true, 'ipH-H-W-0-H-X-fip+.');
        Cell('f', 'W0W', '', true, 'ipH-H-W-0-H-W-fip+.');
        Cell('f', 'W0S', '', true, 'ipH-H-W-0-rS-fip+.');
        Cell('f', 'W0q', '', true, 'ipH-H-W-0-H+q+fip+.');
        Cell('f', 'S1o', '', true, 'ipH-rS-1+H+oip+fip+.');
        Cell('f', 'S1o', 'H', false, 'ipHrS1H!B');
        Cell('f', 'S1U', '', true, 'ipH-rS-1+H+U+fip+.');
        Cell('f', 'S1U', 'H', false, 'ipHrS1H!B');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Handed3_f_8()
    begin
        Cell('f', 'S1X', '', true, 'ipH-rS-1+H-X-fip+.');
        Cell('f', 'S1W', '', true, 'ipH-rS-1+H-W-fip+.');
        Cell('f', 'S1S', '', true, 'ipH-rS-1+!Rip+');
        Cell('f', 'S1q', '', true, 'ipH-rS-1+H+q+fip+.');
        Cell('f', 'S0o', '', true, 'ipH-rS-0-H-oip+fip+.');
        Cell('f', 'S0o', 'H', false, 'ipHrS0Hwof.');
        Cell('f', 'S0U', '', true, 'ipH-rS-0-H-U-fip+.');
        Cell('f', 'S0U', 'H', false, 'ipHrS0HwUf.');
        Cell('f', 'S0X', '', true, 'ipH-rS-0-H-X-fip+.');
        Cell('f', 'S0W', '', true, 'ipH-rS-0-H-W-fip+.');
        Cell('f', 'S0S', '', true, 'ipH-rS-0-!Rip+');
        Cell('f', 'S0q', '', true, 'ipH-rS-0-H+q+fip+.');
        Cell('f', 'q1o', '', true, 'ipH-H+q+1+H+oip+fip+.');
        Cell('f', 'q1o', 'H', false, 'ipHHq1H!B');
        Cell('f', 'q1U', '', true, 'ipH-H+q+1+H+U+fip+.');
        Cell('f', 'q1U', 'H', false, 'ipHHq1H!B');
        Cell('f', 'q1X', '', true, 'ipH-H+q+1+H-X-fip+.');
        Cell('f', 'q1W', '', true, 'ipH-H+q+1+H-W-fip+.');
        Cell('f', 'q1S', '', true, 'ipH-H+q+1+rS+fip+.');
        Cell('f', 'q1q', '', true, 'ipH-H+q+1+H+q+fip+.');
        Cell('f', 'q0o', '', true, 'ipH-H+q+0-H-oip+fip+.');
        Cell('f', 'q0o', 'H', false, 'ipHHq0Hwof.');
        Cell('f', 'q0U', '', true, 'ipH-H+q+0-H-U-fip+.');
        Cell('f', 'q0U', 'H', false, 'ipHHq0HwUf.');
        Cell('f', 'q0X', '', true, 'ipH-H+q+0-H-X-fip+.');
        Cell('f', 'q0W', '', true, 'ipH-H+q+0-H-W-fip+.');
        Cell('f', 'q0S', '', true, 'ipH-H+q+0-rS-fip+.');
        Cell('f', 'q0q', '', true, 'ipH-H+q+0-H+q+fip+.');
        Cell('f', 'o1o', '', true, 'ipH-H-oip+1+H+oip+fip+.');
        Cell('f', 'o1o', 'H', false, 'ipHHoip1H!B');
        Cell('f', 'o1U', '', true, 'ipH-H-oip+1+H+U+fip+.');
        Cell('f', 'o1U', 'H', false, 'ipHHoip1H!B');
        Cell('f', 'o1X', '', true, 'ipH-H-oip+1+H-X-fip+.');
        Cell('f', 'o1W', '', true, 'ipH-H-oip+1+H-W-fip+.');
        Cell('f', 'o1S', '', true, 'ipH-H-oip+1+rS+fip+.');
        Cell('f', 'o1q', '', true, 'ipH-H-oip+1+H+q+fip+.');
        Cell('f', 'o0o', '', true, 'ipH-H-oip+0-H-oip+fip+.');
        Cell('f', 'o0o', 'H', false, 'ipHHoip0Hwof.');
        Cell('f', 'o0U', '', true, 'ipH-H-oip+0-H-U-fip+.');
        Cell('f', 'o0U', 'H', false, 'ipHHoip0HwUf.');
        Cell('f', 'o0X', '', true, 'ipH-H-oip+0-H-X-fip+.');
        Cell('f', 'o0W', '', true, 'ipH-H-oip+0-H-W-fip+.');
        Cell('f', 'o0S', '', true, 'ipH-H-oip+0-rS-fip+.');
        Cell('f', 'o0q', '', true, 'ipH-H-oip+0-H+q+fip+.');
        Cell('f', 'U1o', '', true, 'ipH-H-U-1+H+oip+fip+.');
        Cell('f', 'U1o', 'H', false, 'ipHHU1H!B');
        Cell('f', 'U1U', '', true, 'ipH-H-U-1+H+U+fip+.');
        Cell('f', 'U1U', 'H', false, 'ipHHU1H!B');
        Cell('f', 'U1X', '', true, 'ipH-H-U-1+H-X-fip+.');
        Cell('f', 'U1W', '', true, 'ipH-H-U-1+H-W-fip+.');
        Cell('f', 'U1S', '', true, 'ipH-H-U-1+rS+fip+.');
        Cell('f', 'U1q', '', true, 'ipH-H-U-1+H+q+fip+.');
        Cell('f', 'U0o', '', true, 'ipH-H-U-0-H-oip+fip+.');
        Cell('f', 'U0o', 'H', false, 'ipHHU0Hwof.');
        Cell('f', 'U0U', '', true, 'ipH-H-U-0-H-U-fip+.');
        Cell('f', 'U0U', 'H', false, 'ipHHU0HwUf.');
        Cell('f', 'U0X', '', true, 'ipH-H-U-0-H-X-fip+.');
        Cell('f', 'U0W', '', true, 'ipH-H-U-0-H-W-fip+.');
        Cell('f', 'U0S', '', true, 'ipH-H-U-0-rS-fip+.');
        Cell('f', 'U0q', '', true, 'ipH-H-U-0-H+q+fip+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Second3_n_1()
    begin
        Cell('n', '>1Xo', '', true, 'ipH+ip1+H-X-H-oip+nip+.');
        Cell('n', '>1Xo', 'H', false, 'ipHip1HXH!B');
        Cell('n', '>1XU', '', true, 'ipH+ip1+H-X-H-U-nip+.');
        Cell('n', '>1XU', 'H', false, 'ipHip1HXH!B');
        Cell('n', '>1XX', '', true, 'ipH+ip1+H-X-H-X-nip+.');
        Cell('n', '>1XW', '', true, 'ipH+ip1+H-X-H-W-nip+.');
        Cell('n', '>1XS', '', true, 'ipH+ip1+H-X-rS-nip+.');
        Cell('n', '>1Xq', '', true, 'ipH+ip1+H-X-H+q+nip+.');
        Cell('n', '>1Wo', '', true, 'ipH+ip1+H-W-H-oip+nip+.');
        Cell('n', '>1Wo', 'H', false, 'ipHip1HWH!B');
        Cell('n', '>1WU', '', true, 'ipH+ip1+H-W-H-U-nip+.');
        Cell('n', '>1WU', 'H', false, 'ipHip1HWH!B');
        Cell('n', '>1WX', '', true, 'ipH+ip1+H-W-H-X-nip+.');
        Cell('n', '>1WW', '', true, 'ipH+ip1+H-W-H-W-nip+.');
        Cell('n', '>1WS', '', true, 'ipH+ip1+H-W-rS-nip+.');
        Cell('n', '>1Wq', '', true, 'ipH+ip1+H-W-H+q+nip+.');
        Cell('n', '>1So', '', true, 'ipH+ip1+rS+H+oip+nip+.');
        Cell('n', '>1So', 'H', false, 'ipHip1rSH!B');
        Cell('n', '>1SU', '', true, 'ipH+ip1+rS+H+U+nip+.');
        Cell('n', '>1SU', 'H', false, 'ipHip1rSH!B');
        Cell('n', '>1SX', '', true, 'ipH+ip1+rS+H-X-nip+.');
        Cell('n', '>1SW', '', true, 'ipH+ip1+rS+H-W-nip+.');
        Cell('n', '>1SS', '', true, 'ipH+ip1+rS+!Rip+');
        Cell('n', '>1Sq', '', true, 'ipH+ip1+rS+H+q+nip+.');
        Cell('n', '>1qo', '', true, 'ipH+ip1+H+q+H+oip+nip+.');
        Cell('n', '>1qo', 'H', false, 'ipHip1HqH!B');
        Cell('n', '>1qU', '', true, 'ipH+ip1+H+q+H+U+nip+.');
        Cell('n', '>1qU', 'H', false, 'ipHip1HqH!B');
        Cell('n', '>1qX', '', true, 'ipH+ip1+H+q+H-X-nip+.');
        Cell('n', '>1qW', '', true, 'ipH+ip1+H+q+H-W-nip+.');
        Cell('n', '>1qS', '', true, 'ipH+ip1+H+q+rS+nip+.');
        Cell('n', '>1qq', '', true, 'ipH+ip1+H+q+H+q+nip+.');
        Cell('n', '>1oo', '', true, 'ipH+ip1+H+oip+H+oip+nip+.');
        Cell('n', '>1oo', 'H', false, 'ipHip1HoipH!B');
        Cell('n', '>1oU', '', true, 'ipH+ip1+H+oip+H+U+nip+.');
        Cell('n', '>1oU', 'H', false, 'ipHip1HoipH!B');
        Cell('n', '>1oX', '', true, 'ipH+ip1+H+oip+H-X-nip+.');
        Cell('n', '>1oW', '', true, 'ipH+ip1+H+oip+H-W-nip+.');
        Cell('n', '>1oS', '', true, 'ipH+ip1+H+oip+rS+nip+.');
        Cell('n', '>1oq', '', true, 'ipH+ip1+H+oip+H+q+nip+.');
        Cell('n', '>1Uo', '', true, 'ipH+ip1+H+U+H+oip+nip+.');
        Cell('n', '>1Uo', 'H', false, 'ipHip1HUH!B');
        Cell('n', '>1UU', '', true, 'ipH+ip1+H+U+H+U+nip+.');
        Cell('n', '>1UU', 'H', false, 'ipHip1HUH!B');
        Cell('n', '>1UX', '', true, 'ipH+ip1+H+U+H-X-nip+.');
        Cell('n', '>1UW', '', true, 'ipH+ip1+H+U+H-W-nip+.');
        Cell('n', '>1US', '', true, 'ipH+ip1+H+U+rS+nip+.');
        Cell('n', '>1Uq', '', true, 'ipH+ip1+H+U+H+q+nip+.');
        Cell('n', '>0Xo', '', true, 'ipH+ip0-H-X-H-oip+nip+.');
        Cell('n', '>0Xo', 'H', false, 'ipHip0HXH!B');
        Cell('n', '>0XU', '', true, 'ipH+ip0-H-X-H-U-nip+.');
        Cell('n', '>0XU', 'H', false, 'ipHip0HXH!B');
        Cell('n', '>0XX', '', true, 'ipH+ip0-H-X-H-X-nip+.');
        Cell('n', '>0XW', '', true, 'ipH+ip0-H-X-H-W-nip+.');
        Cell('n', '>0XS', '', true, 'ipH+ip0-H-X-rS-nip+.');
        Cell('n', '>0Xq', '', true, 'ipH+ip0-H-X-H+q+nip+.');
        Cell('n', '>0Wo', '', true, 'ipH+ip0-H-W-H-oip+nip+.');
        Cell('n', '>0Wo', 'H', false, 'ipHip0HWH!B');
        Cell('n', '>0WU', '', true, 'ipH+ip0-H-W-H-U-nip+.');
        Cell('n', '>0WU', 'H', false, 'ipHip0HWH!B');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Second3_n_2()
    begin
        Cell('n', '>0WX', '', true, 'ipH+ip0-H-W-H-X-nip+.');
        Cell('n', '>0WW', '', true, 'ipH+ip0-H-W-H-W-nip+.');
        Cell('n', '>0WS', '', true, 'ipH+ip0-H-W-rS-nip+.');
        Cell('n', '>0Wq', '', true, 'ipH+ip0-H-W-H+q+nip+.');
        Cell('n', '>0So', '', true, 'ipH+ip0-rS-H-oip+nip+.');
        Cell('n', '>0So', 'H', false, 'ipHip0rSH!B');
        Cell('n', '>0SU', '', true, 'ipH+ip0-rS-H-U-nip+.');
        Cell('n', '>0SU', 'H', false, 'ipHip0rSH!B');
        Cell('n', '>0SX', '', true, 'ipH+ip0-rS-H-X-nip+.');
        Cell('n', '>0SW', '', true, 'ipH+ip0-rS-H-W-nip+.');
        Cell('n', '>0SS', '', true, 'ipH+ip0-rS-!Rip+');
        Cell('n', '>0Sq', '', true, 'ipH+ip0-rS-H+q+nip+.');
        Cell('n', '>0qo', '', true, 'ipH+ip0-H+q+H+oip+nip+.');
        Cell('n', '>0qo', 'H', false, 'ipHip0HqH!B');
        Cell('n', '>0qU', '', true, 'ipH+ip0-H+q+H+U+nip+.');
        Cell('n', '>0qU', 'H', false, 'ipHip0HqH!B');
        Cell('n', '>0qX', '', true, 'ipH+ip0-H+q+H-X-nip+.');
        Cell('n', '>0qW', '', true, 'ipH+ip0-H+q+H-W-nip+.');
        Cell('n', '>0qS', '', true, 'ipH+ip0-H+q+rS+nip+.');
        Cell('n', '>0qq', '', true, 'ipH+ip0-H+q+H+q+nip+.');
        Cell('n', '>0oo', '', true, 'ipH+ip0-H-oip+H+oip+nip+.');
        Cell('n', '>0oo', 'H', false, 'ipHip0HoipH!B');
        Cell('n', '>0oU', '', true, 'ipH+ip0-H-oip+H+U+nip+.');
        Cell('n', '>0oU', 'H', false, 'ipHip0HoipH!B');
        Cell('n', '>0oX', '', true, 'ipH+ip0-H-oip+H-X-nip+.');
        Cell('n', '>0oW', '', true, 'ipH+ip0-H-oip+H-W-nip+.');
        Cell('n', '>0oS', '', true, 'ipH+ip0-H-oip+rS+nip+.');
        Cell('n', '>0oq', '', true, 'ipH+ip0-H-oip+H+q+nip+.');
        Cell('n', '>0Uo', '', true, 'ipH+ip0-H-U-H-oip+nip+.');
        Cell('n', '>0Uo', 'H', false, 'ipHip0HUH!B');
        Cell('n', '>0UU', '', true, 'ipH+ip0-H-U-H-U-nip+.');
        Cell('n', '>0UU', 'H', false, 'ipHip0HUH!B');
        Cell('n', '>0UX', '', true, 'ipH+ip0-H-U-H-X-nip+.');
        Cell('n', '>0UW', '', true, 'ipH+ip0-H-U-H-W-nip+.');
        Cell('n', '>0US', '', true, 'ipH+ip0-H-U-rS-nip+.');
        Cell('n', '>0Uq', '', true, 'ipH+ip0-H-U-H+q+nip+.');
        Cell('n', '>XXo', '', true, 'ipH+ipH-X-H-X-H-oip+nip+.');
        Cell('n', '>XXo', 'H', false, 'ipHipHXHXH!B');
        Cell('n', '>XXU', '', true, 'ipH+ipH-X-H-X-H-U-nip+.');
        Cell('n', '>XXU', 'H', false, 'ipHipHXHXH!B');
        Cell('n', '>XXX', '', true, 'ipH+ipH-X-H-X-H-X-nip+.');
        Cell('n', '>XXW', '', true, 'ipH+ipH-X-H-X-H-W-nip+.');
        Cell('n', '>XXS', '', true, 'ipH+ipH-X-H-X-rS-nip+.');
        Cell('n', '>XXq', '', true, 'ipH+ipH-X-H-X-H+q+nip+.');
        Cell('n', '>XWo', '', true, 'ipH+ipH-X-H-W-H-oip+nip+.');
        Cell('n', '>XWo', 'H', false, 'ipHipHXHWH!B');
        Cell('n', '>XWU', '', true, 'ipH+ipH-X-H-W-H-U-nip+.');
        Cell('n', '>XWU', 'H', false, 'ipHipHXHWH!B');
        Cell('n', '>XWX', '', true, 'ipH+ipH-X-H-W-H-X-nip+.');
        Cell('n', '>XWW', '', true, 'ipH+ipH-X-H-W-H-W-nip+.');
        Cell('n', '>XWS', '', true, 'ipH+ipH-X-H-W-rS-nip+.');
        Cell('n', '>XWq', '', true, 'ipH+ipH-X-H-W-H+q+nip+.');
        Cell('n', '>XSo', '', true, 'ipH+ipH-X-rS-H-oip+nip+.');
        Cell('n', '>XSo', 'H', false, 'ipHipHXrSH!B');
        Cell('n', '>XSU', '', true, 'ipH+ipH-X-rS-H-U-nip+.');
        Cell('n', '>XSU', 'H', false, 'ipHipHXrSH!B');
        Cell('n', '>XSX', '', true, 'ipH+ipH-X-rS-H-X-nip+.');
        Cell('n', '>XSW', '', true, 'ipH+ipH-X-rS-H-W-nip+.');
        Cell('n', '>XSS', '', true, 'ipH+ipH-X-rS-!Rip+');
        Cell('n', '>XSq', '', true, 'ipH+ipH-X-rS-H+q+nip+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Second3_n_3()
    begin
        Cell('n', '>Xqo', '', true, 'ipH+ipH-X-H+q+H+oip+nip+.');
        Cell('n', '>Xqo', 'H', false, 'ipHipHXHqH!B');
        Cell('n', '>XqU', '', true, 'ipH+ipH-X-H+q+H+U+nip+.');
        Cell('n', '>XqU', 'H', false, 'ipHipHXHqH!B');
        Cell('n', '>XqX', '', true, 'ipH+ipH-X-H+q+H-X-nip+.');
        Cell('n', '>XqW', '', true, 'ipH+ipH-X-H+q+H-W-nip+.');
        Cell('n', '>XqS', '', true, 'ipH+ipH-X-H+q+rS+nip+.');
        Cell('n', '>Xqq', '', true, 'ipH+ipH-X-H+q+H+q+nip+.');
        Cell('n', '>Xoo', '', true, 'ipH+ipH-X-H-oip+H+oip+nip+.');
        Cell('n', '>Xoo', 'H', false, 'ipHipHXHoipH!B');
        Cell('n', '>XoU', '', true, 'ipH+ipH-X-H-oip+H+U+nip+.');
        Cell('n', '>XoU', 'H', false, 'ipHipHXHoipH!B');
        Cell('n', '>XoX', '', true, 'ipH+ipH-X-H-oip+H-X-nip+.');
        Cell('n', '>XoW', '', true, 'ipH+ipH-X-H-oip+H-W-nip+.');
        Cell('n', '>XoS', '', true, 'ipH+ipH-X-H-oip+rS+nip+.');
        Cell('n', '>Xoq', '', true, 'ipH+ipH-X-H-oip+H+q+nip+.');
        Cell('n', '>XUo', '', true, 'ipH+ipH-X-H-U-H-oip+nip+.');
        Cell('n', '>XUo', 'H', false, 'ipHipHXHUH!B');
        Cell('n', '>XUU', '', true, 'ipH+ipH-X-H-U-H-U-nip+.');
        Cell('n', '>XUU', 'H', false, 'ipHipHXHUH!B');
        Cell('n', '>XUX', '', true, 'ipH+ipH-X-H-U-H-X-nip+.');
        Cell('n', '>XUW', '', true, 'ipH+ipH-X-H-U-H-W-nip+.');
        Cell('n', '>XUS', '', true, 'ipH+ipH-X-H-U-rS-nip+.');
        Cell('n', '>XUq', '', true, 'ipH+ipH-X-H-U-H+q+nip+.');
        Cell('n', '>WXo', '', true, 'ipH+ipH-W-H-X-H-oip+nip+.');
        Cell('n', '>WXo', 'H', false, 'ipHipHWHXH!B');
        Cell('n', '>WXU', '', true, 'ipH+ipH-W-H-X-H-U-nip+.');
        Cell('n', '>WXU', 'H', false, 'ipHipHWHXH!B');
        Cell('n', '>WXX', '', true, 'ipH+ipH-W-H-X-H-X-nip+.');
        Cell('n', '>WXW', '', true, 'ipH+ipH-W-H-X-H-W-nip+.');
        Cell('n', '>WXS', '', true, 'ipH+ipH-W-H-X-rS-nip+.');
        Cell('n', '>WXq', '', true, 'ipH+ipH-W-H-X-H+q+nip+.');
        Cell('n', '>WWo', '', true, 'ipH+ipH-W-H-W-H-oip+nip+.');
        Cell('n', '>WWo', 'H', false, 'ipHipHWHWH!B');
        Cell('n', '>WWU', '', true, 'ipH+ipH-W-H-W-H-U-nip+.');
        Cell('n', '>WWU', 'H', false, 'ipHipHWHWH!B');
        Cell('n', '>WWX', '', true, 'ipH+ipH-W-H-W-H-X-nip+.');
        Cell('n', '>WWW', '', true, 'ipH+ipH-W-H-W-H-W-nip+.');
        Cell('n', '>WWS', '', true, 'ipH+ipH-W-H-W-rS-nip+.');
        Cell('n', '>WWq', '', true, 'ipH+ipH-W-H-W-H+q+nip+.');
        Cell('n', '>WSo', '', true, 'ipH+ipH-W-rS-H-oip+nip+.');
        Cell('n', '>WSo', 'H', false, 'ipHipHWrSH!B');
        Cell('n', '>WSU', '', true, 'ipH+ipH-W-rS-H-U-nip+.');
        Cell('n', '>WSU', 'H', false, 'ipHipHWrSH!B');
        Cell('n', '>WSX', '', true, 'ipH+ipH-W-rS-H-X-nip+.');
        Cell('n', '>WSW', '', true, 'ipH+ipH-W-rS-H-W-nip+.');
        Cell('n', '>WSS', '', true, 'ipH+ipH-W-rS-!Rip+');
        Cell('n', '>WSq', '', true, 'ipH+ipH-W-rS-H+q+nip+.');
        Cell('n', '>Wqo', '', true, 'ipH+ipH-W-H+q+H+oip+nip+.');
        Cell('n', '>Wqo', 'H', false, 'ipHipHWHqH!B');
        Cell('n', '>WqU', '', true, 'ipH+ipH-W-H+q+H+U+nip+.');
        Cell('n', '>WqU', 'H', false, 'ipHipHWHqH!B');
        Cell('n', '>WqX', '', true, 'ipH+ipH-W-H+q+H-X-nip+.');
        Cell('n', '>WqW', '', true, 'ipH+ipH-W-H+q+H-W-nip+.');
        Cell('n', '>WqS', '', true, 'ipH+ipH-W-H+q+rS+nip+.');
        Cell('n', '>Wqq', '', true, 'ipH+ipH-W-H+q+H+q+nip+.');
        Cell('n', '>Woo', '', true, 'ipH+ipH-W-H-oip+H+oip+nip+.');
        Cell('n', '>Woo', 'H', false, 'ipHipHWHoipH!B');
        Cell('n', '>WoU', '', true, 'ipH+ipH-W-H-oip+H+U+nip+.');
        Cell('n', '>WoU', 'H', false, 'ipHipHWHoipH!B');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Second3_n_4()
    begin
        Cell('n', '>WoX', '', true, 'ipH+ipH-W-H-oip+H-X-nip+.');
        Cell('n', '>WoW', '', true, 'ipH+ipH-W-H-oip+H-W-nip+.');
        Cell('n', '>WoS', '', true, 'ipH+ipH-W-H-oip+rS+nip+.');
        Cell('n', '>Woq', '', true, 'ipH+ipH-W-H-oip+H+q+nip+.');
        Cell('n', '>WUo', '', true, 'ipH+ipH-W-H-U-H-oip+nip+.');
        Cell('n', '>WUo', 'H', false, 'ipHipHWHUH!B');
        Cell('n', '>WUU', '', true, 'ipH+ipH-W-H-U-H-U-nip+.');
        Cell('n', '>WUU', 'H', false, 'ipHipHWHUH!B');
        Cell('n', '>WUX', '', true, 'ipH+ipH-W-H-U-H-X-nip+.');
        Cell('n', '>WUW', '', true, 'ipH+ipH-W-H-U-H-W-nip+.');
        Cell('n', '>WUS', '', true, 'ipH+ipH-W-H-U-rS-nip+.');
        Cell('n', '>WUq', '', true, 'ipH+ipH-W-H-U-H+q+nip+.');
        Cell('n', '>SXo', '', true, 'ipH+iprS+H-X-H-oip+nip+.');
        Cell('n', '>SXo', 'H', false, 'ipHiprSHXH!B');
        Cell('n', '>SXU', '', true, 'ipH+iprS+H-X-H-U-nip+.');
        Cell('n', '>SXU', 'H', false, 'ipHiprSHXH!B');
        Cell('n', '>SXX', '', true, 'ipH+iprS+H-X-H-X-nip+.');
        Cell('n', '>SXW', '', true, 'ipH+iprS+H-X-H-W-nip+.');
        Cell('n', '>SXS', '', true, 'ipH+iprS+H-X-!Rip+');
        Cell('n', '>SXq', '', true, 'ipH+iprS+H-X-H+q+nip+.');
        Cell('n', '>SWo', '', true, 'ipH+iprS+H-W-H-oip+nip+.');
        Cell('n', '>SWo', 'H', false, 'ipHiprSHWH!B');
        Cell('n', '>SWU', '', true, 'ipH+iprS+H-W-H-U-nip+.');
        Cell('n', '>SWU', 'H', false, 'ipHiprSHWH!B');
        Cell('n', '>SWX', '', true, 'ipH+iprS+H-W-H-X-nip+.');
        Cell('n', '>SWW', '', true, 'ipH+iprS+H-W-H-W-nip+.');
        Cell('n', '>SWS', '', true, 'ipH+iprS+H-W-!Rip+');
        Cell('n', '>SWq', '', true, 'ipH+iprS+H-W-H+q+nip+.');
        Cell('n', '>SSo', '', true, 'ipH+iprS+!Rip+');
        Cell('n', '>SSo', 'H', false, 'ipHiprS!R');
        Cell('n', '>SSU', '', true, 'ipH+iprS+!Rip+');
        Cell('n', '>SSU', 'H', false, 'ipHiprS!R');
        Cell('n', '>SSX', '', true, 'ipH+iprS+!Rip+');
        Cell('n', '>SSW', '', true, 'ipH+iprS+!Rip+');
        Cell('n', '>SSS', '', true, 'ipH+iprS+!Rip+');
        Cell('n', '>SSq', '', true, 'ipH+iprS+!Rip+');
        Cell('n', '>Sqo', '', true, 'ipH+iprS+H+q+H+oip+nip+.');
        Cell('n', '>Sqo', 'H', false, 'ipHiprSHqH!B');
        Cell('n', '>SqU', '', true, 'ipH+iprS+H+q+H+U+nip+.');
        Cell('n', '>SqU', 'H', false, 'ipHiprSHqH!B');
        Cell('n', '>SqX', '', true, 'ipH+iprS+H+q+H-X-nip+.');
        Cell('n', '>SqW', '', true, 'ipH+iprS+H+q+H-W-nip+.');
        Cell('n', '>SqS', '', true, 'ipH+iprS+H+q+!Rip+');
        Cell('n', '>Sqq', '', true, 'ipH+iprS+H+q+H+q+nip+.');
        Cell('n', '>Soo', '', true, 'ipH+iprS+H+oip+H+oip+nip+.');
        Cell('n', '>Soo', 'H', false, 'ipHiprSHoipH!B');
        Cell('n', '>SoU', '', true, 'ipH+iprS+H+oip+H+U+nip+.');
        Cell('n', '>SoU', 'H', false, 'ipHiprSHoipH!B');
        Cell('n', '>SoX', '', true, 'ipH+iprS+H+oip+H-X-nip+.');
        Cell('n', '>SoW', '', true, 'ipH+iprS+H+oip+H-W-nip+.');
        Cell('n', '>SoS', '', true, 'ipH+iprS+H+oip+rS+nip+.');
        Cell('n', '>Soq', '', true, 'ipH+iprS+H+oip+H+q+nip+.');
        Cell('n', '>SUo', '', true, 'ipH+iprS+H+U+H+oip+nip+.');
        Cell('n', '>SUo', 'H', false, 'ipHiprSHUH!B');
        Cell('n', '>SUU', '', true, 'ipH+iprS+H+U+H+U+nip+.');
        Cell('n', '>SUU', 'H', false, 'ipHiprSHUH!B');
        Cell('n', '>SUX', '', true, 'ipH+iprS+H+U+H-X-nip+.');
        Cell('n', '>SUW', '', true, 'ipH+iprS+H+U+H-W-nip+.');
        Cell('n', '>SUS', '', true, 'ipH+iprS+H+U+!Rip+');
        Cell('n', '>SUq', '', true, 'ipH+iprS+H+U+H+q+nip+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Second3_n_5()
    begin
        Cell('n', '>qXo', '', true, 'ipH+ipH+q+H-X-H-oip+nip+.');
        Cell('n', '>qXo', 'H', false, 'ipHipHqHXH!B');
        Cell('n', '>qXU', '', true, 'ipH+ipH+q+H-X-H-U-nip+.');
        Cell('n', '>qXU', 'H', false, 'ipHipHqHXH!B');
        Cell('n', '>qXX', '', true, 'ipH+ipH+q+H-X-H-X-nip+.');
        Cell('n', '>qXW', '', true, 'ipH+ipH+q+H-X-H-W-nip+.');
        Cell('n', '>qXS', '', true, 'ipH+ipH+q+H-X-rS-nip+.');
        Cell('n', '>qXq', '', true, 'ipH+ipH+q+H-X-H+q+nip+.');
        Cell('n', '>qWo', '', true, 'ipH+ipH+q+H-W-H-oip+nip+.');
        Cell('n', '>qWo', 'H', false, 'ipHipHqHWH!B');
        Cell('n', '>qWU', '', true, 'ipH+ipH+q+H-W-H-U-nip+.');
        Cell('n', '>qWU', 'H', false, 'ipHipHqHWH!B');
        Cell('n', '>qWX', '', true, 'ipH+ipH+q+H-W-H-X-nip+.');
        Cell('n', '>qWW', '', true, 'ipH+ipH+q+H-W-H-W-nip+.');
        Cell('n', '>qWS', '', true, 'ipH+ipH+q+H-W-rS-nip+.');
        Cell('n', '>qWq', '', true, 'ipH+ipH+q+H-W-H+q+nip+.');
        Cell('n', '>qSo', '', true, 'ipH+ipH+q+rS+H+oip+nip+.');
        Cell('n', '>qSo', 'H', false, 'ipHipHqrSH!B');
        Cell('n', '>qSU', '', true, 'ipH+ipH+q+rS+H+U+nip+.');
        Cell('n', '>qSU', 'H', false, 'ipHipHqrSH!B');
        Cell('n', '>qSX', '', true, 'ipH+ipH+q+rS+H-X-nip+.');
        Cell('n', '>qSW', '', true, 'ipH+ipH+q+rS+H-W-nip+.');
        Cell('n', '>qSS', '', true, 'ipH+ipH+q+rS+!Rip+');
        Cell('n', '>qSq', '', true, 'ipH+ipH+q+rS+H+q+nip+.');
        Cell('n', '>qqo', '', true, 'ipH+ipH+q+H+q+H+oip+nip+.');
        Cell('n', '>qqo', 'H', false, 'ipHipHqHqH!B');
        Cell('n', '>qqU', '', true, 'ipH+ipH+q+H+q+H+U+nip+.');
        Cell('n', '>qqU', 'H', false, 'ipHipHqHqH!B');
        Cell('n', '>qqX', '', true, 'ipH+ipH+q+H+q+H-X-nip+.');
        Cell('n', '>qqW', '', true, 'ipH+ipH+q+H+q+H-W-nip+.');
        Cell('n', '>qqS', '', true, 'ipH+ipH+q+H+q+rS+nip+.');
        Cell('n', '>qqq', '', true, 'ipH+ipH+q+H+q+H+q+nip+.');
        Cell('n', '>qoo', '', true, 'ipH+ipH+q+H+oip+H+oip+nip+.');
        Cell('n', '>qoo', 'H', false, 'ipHipHqHoipH!B');
        Cell('n', '>qoU', '', true, 'ipH+ipH+q+H+oip+H+U+nip+.');
        Cell('n', '>qoU', 'H', false, 'ipHipHqHoipH!B');
        Cell('n', '>qoX', '', true, 'ipH+ipH+q+H+oip+H-X-nip+.');
        Cell('n', '>qoW', '', true, 'ipH+ipH+q+H+oip+H-W-nip+.');
        Cell('n', '>qoS', '', true, 'ipH+ipH+q+H+oip+rS+nip+.');
        Cell('n', '>qoq', '', true, 'ipH+ipH+q+H+oip+H+q+nip+.');
        Cell('n', '>qUo', '', true, 'ipH+ipH+q+H+U+H+oip+nip+.');
        Cell('n', '>qUo', 'H', false, 'ipHipHqHUH!B');
        Cell('n', '>qUU', '', true, 'ipH+ipH+q+H+U+H+U+nip+.');
        Cell('n', '>qUU', 'H', false, 'ipHipHqHUH!B');
        Cell('n', '>qUX', '', true, 'ipH+ipH+q+H+U+H-X-nip+.');
        Cell('n', '>qUW', '', true, 'ipH+ipH+q+H+U+H-W-nip+.');
        Cell('n', '>qUS', '', true, 'ipH+ipH+q+H+U+rS+nip+.');
        Cell('n', '>qUq', '', true, 'ipH+ipH+q+H+U+H+q+nip+.');
        Cell('n', '>oXo', '', true, 'ipH+ipH+oip+H-X-H-oip+nip+.');
        Cell('n', '>oXo', 'H', false, 'ipHipHoipHXH!B');
        Cell('n', '>oXU', '', true, 'ipH+ipH+oip+H-X-H-U-nip+.');
        Cell('n', '>oXU', 'H', false, 'ipHipHoipHXH!B');
        Cell('n', '>oXX', '', true, 'ipH+ipH+oip+H-X-H-X-nip+.');
        Cell('n', '>oXW', '', true, 'ipH+ipH+oip+H-X-H-W-nip+.');
        Cell('n', '>oXS', '', true, 'ipH+ipH+oip+H-X-rS-nip+.');
        Cell('n', '>oXq', '', true, 'ipH+ipH+oip+H-X-H+q+nip+.');
        Cell('n', '>oWo', '', true, 'ipH+ipH+oip+H-W-H-oip+nip+.');
        Cell('n', '>oWo', 'H', false, 'ipHipHoipHWH!B');
        Cell('n', '>oWU', '', true, 'ipH+ipH+oip+H-W-H-U-nip+.');
        Cell('n', '>oWU', 'H', false, 'ipHipHoipHWH!B');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Second3_n_6()
    begin
        Cell('n', '>oWX', '', true, 'ipH+ipH+oip+H-W-H-X-nip+.');
        Cell('n', '>oWW', '', true, 'ipH+ipH+oip+H-W-H-W-nip+.');
        Cell('n', '>oWS', '', true, 'ipH+ipH+oip+H-W-rS-nip+.');
        Cell('n', '>oWq', '', true, 'ipH+ipH+oip+H-W-H+q+nip+.');
        Cell('n', '>oSo', '', true, 'ipH+ipH+oip+rS+H+oip+nip+.');
        Cell('n', '>oSo', 'H', false, 'ipHipHoiprSH!B');
        Cell('n', '>oSU', '', true, 'ipH+ipH+oip+rS+H+U+nip+.');
        Cell('n', '>oSU', 'H', false, 'ipHipHoiprSH!B');
        Cell('n', '>oSX', '', true, 'ipH+ipH+oip+rS+H-X-nip+.');
        Cell('n', '>oSW', '', true, 'ipH+ipH+oip+rS+H-W-nip+.');
        Cell('n', '>oSS', '', true, 'ipH+ipH+oip+rS+!Rip+');
        Cell('n', '>oSq', '', true, 'ipH+ipH+oip+rS+H+q+nip+.');
        Cell('n', '>oqo', '', true, 'ipH+ipH+oip+H+q+H+oip+nip+.');
        Cell('n', '>oqo', 'H', false, 'ipHipHoipHqH!B');
        Cell('n', '>oqU', '', true, 'ipH+ipH+oip+H+q+H+U+nip+.');
        Cell('n', '>oqU', 'H', false, 'ipHipHoipHqH!B');
        Cell('n', '>oqX', '', true, 'ipH+ipH+oip+H+q+H-X-nip+.');
        Cell('n', '>oqW', '', true, 'ipH+ipH+oip+H+q+H-W-nip+.');
        Cell('n', '>oqS', '', true, 'ipH+ipH+oip+H+q+rS+nip+.');
        Cell('n', '>oqq', '', true, 'ipH+ipH+oip+H+q+H+q+nip+.');
        Cell('n', '>ooo', '', true, 'ipH+ipH+oip+H+oip+H+oip+nip+.');
        Cell('n', '>ooo', 'H', false, 'ipHipHoipHoipH!B');
        Cell('n', '>ooU', '', true, 'ipH+ipH+oip+H+oip+H+U+nip+.');
        Cell('n', '>ooU', 'H', false, 'ipHipHoipHoipH!B');
        Cell('n', '>ooX', '', true, 'ipH+ipH+oip+H+oip+H-X-nip+.');
        Cell('n', '>ooW', '', true, 'ipH+ipH+oip+H+oip+H-W-nip+.');
        Cell('n', '>ooS', '', true, 'ipH+ipH+oip+H+oip+rS+nip+.');
        Cell('n', '>ooq', '', true, 'ipH+ipH+oip+H+oip+H+q+nip+.');
        Cell('n', '>oUo', '', true, 'ipH+ipH+oip+H+U+H+oip+nip+.');
        Cell('n', '>oUo', 'H', false, 'ipHipHoipHUH!B');
        Cell('n', '>oUU', '', true, 'ipH+ipH+oip+H+U+H+U+nip+.');
        Cell('n', '>oUU', 'H', false, 'ipHipHoipHUH!B');
        Cell('n', '>oUX', '', true, 'ipH+ipH+oip+H+U+H-X-nip+.');
        Cell('n', '>oUW', '', true, 'ipH+ipH+oip+H+U+H-W-nip+.');
        Cell('n', '>oUS', '', true, 'ipH+ipH+oip+H+U+rS+nip+.');
        Cell('n', '>oUq', '', true, 'ipH+ipH+oip+H+U+H+q+nip+.');
        Cell('n', '>UXo', '', true, 'ipH+ipH+U+H-X-H-oip+nip+.');
        Cell('n', '>UXo', 'H', false, 'ipHipHUHXH!B');
        Cell('n', '>UXU', '', true, 'ipH+ipH+U+H-X-H-U-nip+.');
        Cell('n', '>UXU', 'H', false, 'ipHipHUHXH!B');
        Cell('n', '>UXX', '', true, 'ipH+ipH+U+H-X-H-X-nip+.');
        Cell('n', '>UXW', '', true, 'ipH+ipH+U+H-X-H-W-nip+.');
        Cell('n', '>UXS', '', true, 'ipH+ipH+U+H-X-rS-nip+.');
        Cell('n', '>UXq', '', true, 'ipH+ipH+U+H-X-H+q+nip+.');
        Cell('n', '>UWo', '', true, 'ipH+ipH+U+H-W-H-oip+nip+.');
        Cell('n', '>UWo', 'H', false, 'ipHipHUHWH!B');
        Cell('n', '>UWU', '', true, 'ipH+ipH+U+H-W-H-U-nip+.');
        Cell('n', '>UWU', 'H', false, 'ipHipHUHWH!B');
        Cell('n', '>UWX', '', true, 'ipH+ipH+U+H-W-H-X-nip+.');
        Cell('n', '>UWW', '', true, 'ipH+ipH+U+H-W-H-W-nip+.');
        Cell('n', '>UWS', '', true, 'ipH+ipH+U+H-W-rS-nip+.');
        Cell('n', '>UWq', '', true, 'ipH+ipH+U+H-W-H+q+nip+.');
        Cell('n', '>USo', '', true, 'ipH+ipH+U+rS+H+oip+nip+.');
        Cell('n', '>USo', 'H', false, 'ipHipHUrSH!B');
        Cell('n', '>USU', '', true, 'ipH+ipH+U+rS+H+U+nip+.');
        Cell('n', '>USU', 'H', false, 'ipHipHUrSH!B');
        Cell('n', '>USX', '', true, 'ipH+ipH+U+rS+H-X-nip+.');
        Cell('n', '>USW', '', true, 'ipH+ipH+U+rS+H-W-nip+.');
        Cell('n', '>USS', '', true, 'ipH+ipH+U+rS+!Rip+');
        Cell('n', '>USq', '', true, 'ipH+ipH+U+rS+H+q+nip+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Second3_n_7()
    begin
        Cell('n', '>Uqo', '', true, 'ipH+ipH+U+H+q+H+oip+nip+.');
        Cell('n', '>Uqo', 'H', false, 'ipHipHUHqH!B');
        Cell('n', '>UqU', '', true, 'ipH+ipH+U+H+q+H+U+nip+.');
        Cell('n', '>UqU', 'H', false, 'ipHipHUHqH!B');
        Cell('n', '>UqX', '', true, 'ipH+ipH+U+H+q+H-X-nip+.');
        Cell('n', '>UqW', '', true, 'ipH+ipH+U+H+q+H-W-nip+.');
        Cell('n', '>UqS', '', true, 'ipH+ipH+U+H+q+rS+nip+.');
        Cell('n', '>Uqq', '', true, 'ipH+ipH+U+H+q+H+q+nip+.');
        Cell('n', '>Uoo', '', true, 'ipH+ipH+U+H+oip+H+oip+nip+.');
        Cell('n', '>Uoo', 'H', false, 'ipHipHUHoipH!B');
        Cell('n', '>UoU', '', true, 'ipH+ipH+U+H+oip+H+U+nip+.');
        Cell('n', '>UoU', 'H', false, 'ipHipHUHoipH!B');
        Cell('n', '>UoX', '', true, 'ipH+ipH+U+H+oip+H-X-nip+.');
        Cell('n', '>UoW', '', true, 'ipH+ipH+U+H+oip+H-W-nip+.');
        Cell('n', '>UoS', '', true, 'ipH+ipH+U+H+oip+rS+nip+.');
        Cell('n', '>Uoq', '', true, 'ipH+ipH+U+H+oip+H+q+nip+.');
        Cell('n', '>UUo', '', true, 'ipH+ipH+U+H+U+H+oip+nip+.');
        Cell('n', '>UUo', 'H', false, 'ipHipHUHUH!B');
        Cell('n', '>UUU', '', true, 'ipH+ipH+U+H+U+H+U+nip+.');
        Cell('n', '>UUU', 'H', false, 'ipHipHUHUH!B');
        Cell('n', '>UUX', '', true, 'ipH+ipH+U+H+U+H-X-nip+.');
        Cell('n', '>UUW', '', true, 'ipH+ipH+U+H+U+H-W-nip+.');
        Cell('n', '>UUS', '', true, 'ipH+ipH+U+H+U+rS+nip+.');
        Cell('n', '>UUq', '', true, 'ipH+ipH+U+H+U+H+q+nip+.');
        Cell('n', '>X1o', '', true, 'ipH+ipH-X-1+H+oip+nip+.');
        Cell('n', '>X1o', 'H', false, 'ipHipHX1H!B');
        Cell('n', '>X1U', '', true, 'ipH+ipH-X-1+H+U+nip+.');
        Cell('n', '>X1U', 'H', false, 'ipHipHX1H!B');
        Cell('n', '>X1X', '', true, 'ipH+ipH-X-1+H-X-nip+.');
        Cell('n', '>X1W', '', true, 'ipH+ipH-X-1+H-W-nip+.');
        Cell('n', '>X1S', '', true, 'ipH+ipH-X-1+rS+nip+.');
        Cell('n', '>X1q', '', true, 'ipH+ipH-X-1+H+q+nip+.');
        Cell('n', '>X0o', '', true, 'ipH+ipH-X-0-H-oip+nip+.');
        Cell('n', '>X0o', 'H', false, 'ipHipHX0H!B');
        Cell('n', '>X0U', '', true, 'ipH+ipH-X-0-H-U-nip+.');
        Cell('n', '>X0U', 'H', false, 'ipHipHX0H!B');
        Cell('n', '>X0X', '', true, 'ipH+ipH-X-0-H-X-nip+.');
        Cell('n', '>X0W', '', true, 'ipH+ipH-X-0-H-W-nip+.');
        Cell('n', '>X0S', '', true, 'ipH+ipH-X-0-rS-nip+.');
        Cell('n', '>X0q', '', true, 'ipH+ipH-X-0-H+q+nip+.');
        Cell('n', '>W1o', '', true, 'ipH+ipH-W-1+H+oip+nip+.');
        Cell('n', '>W1o', 'H', false, 'ipHipHW1H!B');
        Cell('n', '>W1U', '', true, 'ipH+ipH-W-1+H+U+nip+.');
        Cell('n', '>W1U', 'H', false, 'ipHipHW1H!B');
        Cell('n', '>W1X', '', true, 'ipH+ipH-W-1+H-X-nip+.');
        Cell('n', '>W1W', '', true, 'ipH+ipH-W-1+H-W-nip+.');
        Cell('n', '>W1S', '', true, 'ipH+ipH-W-1+rS+nip+.');
        Cell('n', '>W1q', '', true, 'ipH+ipH-W-1+H+q+nip+.');
        Cell('n', '>W0o', '', true, 'ipH+ipH-W-0-H-oip+nip+.');
        Cell('n', '>W0o', 'H', false, 'ipHipHW0H!B');
        Cell('n', '>W0U', '', true, 'ipH+ipH-W-0-H-U-nip+.');
        Cell('n', '>W0U', 'H', false, 'ipHipHW0H!B');
        Cell('n', '>W0X', '', true, 'ipH+ipH-W-0-H-X-nip+.');
        Cell('n', '>W0W', '', true, 'ipH+ipH-W-0-H-W-nip+.');
        Cell('n', '>W0S', '', true, 'ipH+ipH-W-0-rS-nip+.');
        Cell('n', '>W0q', '', true, 'ipH+ipH-W-0-H+q+nip+.');
        Cell('n', '>S1o', '', true, 'ipH+iprS+1+H+oip+nip+.');
        Cell('n', '>S1o', 'H', false, 'ipHiprS1H!B');
        Cell('n', '>S1U', '', true, 'ipH+iprS+1+H+U+nip+.');
        Cell('n', '>S1U', 'H', false, 'ipHiprS1H!B');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Second3_n_8()
    begin
        Cell('n', '>S1X', '', true, 'ipH+iprS+1+H-X-nip+.');
        Cell('n', '>S1W', '', true, 'ipH+iprS+1+H-W-nip+.');
        Cell('n', '>S1S', '', true, 'ipH+iprS+1+!Rip+');
        Cell('n', '>S1q', '', true, 'ipH+iprS+1+H+q+nip+.');
        Cell('n', '>S0o', '', true, 'ipH+iprS+0-H-oip+nip+.');
        Cell('n', '>S0o', 'H', false, 'ipHiprS0H!B');
        Cell('n', '>S0U', '', true, 'ipH+iprS+0-H-U-nip+.');
        Cell('n', '>S0U', 'H', false, 'ipHiprS0H!B');
        Cell('n', '>S0X', '', true, 'ipH+iprS+0-H-X-nip+.');
        Cell('n', '>S0W', '', true, 'ipH+iprS+0-H-W-nip+.');
        Cell('n', '>S0S', '', true, 'ipH+iprS+0-!Rip+');
        Cell('n', '>S0q', '', true, 'ipH+iprS+0-H+q+nip+.');
        Cell('n', '>q1o', '', true, 'ipH+ipH+q+1+H+oip+nip+.');
        Cell('n', '>q1o', 'H', false, 'ipHipHq1H!B');
        Cell('n', '>q1U', '', true, 'ipH+ipH+q+1+H+U+nip+.');
        Cell('n', '>q1U', 'H', false, 'ipHipHq1H!B');
        Cell('n', '>q1X', '', true, 'ipH+ipH+q+1+H-X-nip+.');
        Cell('n', '>q1W', '', true, 'ipH+ipH+q+1+H-W-nip+.');
        Cell('n', '>q1S', '', true, 'ipH+ipH+q+1+rS+nip+.');
        Cell('n', '>q1q', '', true, 'ipH+ipH+q+1+H+q+nip+.');
        Cell('n', '>q0o', '', true, 'ipH+ipH+q+0-H-oip+nip+.');
        Cell('n', '>q0o', 'H', false, 'ipHipHq0H!B');
        Cell('n', '>q0U', '', true, 'ipH+ipH+q+0-H-U-nip+.');
        Cell('n', '>q0U', 'H', false, 'ipHipHq0H!B');
        Cell('n', '>q0X', '', true, 'ipH+ipH+q+0-H-X-nip+.');
        Cell('n', '>q0W', '', true, 'ipH+ipH+q+0-H-W-nip+.');
        Cell('n', '>q0S', '', true, 'ipH+ipH+q+0-rS-nip+.');
        Cell('n', '>q0q', '', true, 'ipH+ipH+q+0-H+q+nip+.');
        Cell('n', '>o1o', '', true, 'ipH+ipH+oip+1+H+oip+nip+.');
        Cell('n', '>o1o', 'H', false, 'ipHipHoip1H!B');
        Cell('n', '>o1U', '', true, 'ipH+ipH+oip+1+H+U+nip+.');
        Cell('n', '>o1U', 'H', false, 'ipHipHoip1H!B');
        Cell('n', '>o1X', '', true, 'ipH+ipH+oip+1+H-X-nip+.');
        Cell('n', '>o1W', '', true, 'ipH+ipH+oip+1+H-W-nip+.');
        Cell('n', '>o1S', '', true, 'ipH+ipH+oip+1+rS+nip+.');
        Cell('n', '>o1q', '', true, 'ipH+ipH+oip+1+H+q+nip+.');
        Cell('n', '>o0o', '', true, 'ipH+ipH+oip+0-H-oip+nip+.');
        Cell('n', '>o0o', 'H', false, 'ipHipHoip0H!B');
        Cell('n', '>o0U', '', true, 'ipH+ipH+oip+0-H-U-nip+.');
        Cell('n', '>o0U', 'H', false, 'ipHipHoip0H!B');
        Cell('n', '>o0X', '', true, 'ipH+ipH+oip+0-H-X-nip+.');
        Cell('n', '>o0W', '', true, 'ipH+ipH+oip+0-H-W-nip+.');
        Cell('n', '>o0S', '', true, 'ipH+ipH+oip+0-rS-nip+.');
        Cell('n', '>o0q', '', true, 'ipH+ipH+oip+0-H+q+nip+.');
        Cell('n', '>U1o', '', true, 'ipH+ipH+U+1+H+oip+nip+.');
        Cell('n', '>U1o', 'H', false, 'ipHipHU1H!B');
        Cell('n', '>U1U', '', true, 'ipH+ipH+U+1+H+U+nip+.');
        Cell('n', '>U1U', 'H', false, 'ipHipHU1H!B');
        Cell('n', '>U1X', '', true, 'ipH+ipH+U+1+H-X-nip+.');
        Cell('n', '>U1W', '', true, 'ipH+ipH+U+1+H-W-nip+.');
        Cell('n', '>U1S', '', true, 'ipH+ipH+U+1+rS+nip+.');
        Cell('n', '>U1q', '', true, 'ipH+ipH+U+1+H+q+nip+.');
        Cell('n', '>U0o', '', true, 'ipH+ipH+U+0-H-oip+nip+.');
        Cell('n', '>U0o', 'H', false, 'ipHipHU0H!B');
        Cell('n', '>U0U', '', true, 'ipH+ipH+U+0-H-U-nip+.');
        Cell('n', '>U0U', 'H', false, 'ipHipHU0H!B');
        Cell('n', '>U0X', '', true, 'ipH+ipH+U+0-H-X-nip+.');
        Cell('n', '>U0W', '', true, 'ipH+ipH+U+0-H-W-nip+.');
        Cell('n', '>U0S', '', true, 'ipH+ipH+U+0-rS-nip+.');
        Cell('n', '>U0q', '', true, 'ipH+ipH+U+0-H+q+nip+.');
        Check();
    end;

    local procedure Cell(TestPlan: Text; HandlerPlan: Text; Arm: Text; Getter: Boolean; Expected: Text)
    var
        V: Report "RST Page";
        Row: Record "RST Row";
        Target: Record "RST Target" temporary;
        OutStr: OutStream;
        Step: Text[1];
        I: Integer;
        Got: Text;
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        Target.Data.CreateOutStream(OutStr);
        Log.Set(HandlerPlan, Arm, Getter);
        I := 1;
        repeat
            asserterror
            begin
                while I <= StrLen(TestPlan) do begin
                    Step := CopyStr(TestPlan, I, 1);
                    I += 1;
                    if I > StrLen(TestPlan) then
                        Log.LastStep('T');
                    case Step of
                        '1': V.UseRequestPage(true);
                        '0': V.UseRequestPage(false);
                        'X': V.Execute('');
                        'W': V.Print('');
                        'S': V.SaveAs('', ReportFormat::Xml, OutStr);
                        's': Log.Flag(V.SaveAs('', ReportFormat::Xml, OutStr));
                        'q': Log.Add(V.RunRequestPage());
                        'o': V.Run();
                        'U': V.RunModal();
                        'C': Clear(V);
                        'n': Report.RunModal(Report::"RST Page");
                        'f': Report.RunModal(Report::"RST Page", false, false);
                        't': Report.RunModal(Report::"RST Page", true, false);
                        'r': Report.Run(Report::"RST Page");
                        'g': Report.Run(Report::"RST Page", false, false);
                        'Q': Log.Add(Report.RunRequestPage(Report::"RST Page"));
                    end;
                    Log.Add(Step);
                    if Log.Getter() then
                        Log.Flag(V.UseRequestPage());
                end;
                Error('end');
            end;
            Log.Ended();
            if Getter and (GetLastErrorText() <> 'end') then
                Log.Flag(V.UseRequestPage());
        until I > StrLen(TestPlan);
        Got := Log.Take();
        if Got = Expected then
            Every.Append('|=')
        else begin
            Every.Append('|' + Got);
            Bad := true;
        end;
    end;

    local procedure Check()
    var
        Cells: Text;
        Failed: Boolean;
    begin
        Log.SetQuiet();
        Report.RunModal(Report::"RST Page");
        Cells := Every.ToText();
        Failed := Bad;
        Every.Clear();
        Bad := false;
        if Failed then
            Error('%1', 'cells ' + Cells);
    end;

    [ReportHandler]
    procedure Handler(var Rep: Report "RST Page")
    var
        Mine: Report "RST Page";
        Row: Record "RST Row";
        Target: Record "RST Target" temporary;
        OutStr: OutStream;
        Plan: Text;
        Step: Text[1];
        I: Integer;
        N: Integer;
        OnMine: Boolean;
    begin
        if Log.Quiet() then
            exit;
        N := Log.NextCall();
        Log.Add('H');
        if Log.Getter() then
            Log.Flag(Rep.UseRequestPage());
        Plan := Log.GetPlan();
        if (N > 1) or (Plan = '') then begin
            if Log.Armed() then begin
                Row.Id := 100 + N;
                Row.Insert();
                Log.Add('w');
            end;
            exit;
        end;
        Target.Data.CreateOutStream(OutStr);
        for I := 1 to StrLen(Plan) do begin
            Step := CopyStr(Plan, I, 1);
            if I = StrLen(Plan) then
                Log.LastStep('H');
            if Step = '>' then
                OnMine := true
            else
                if OnMine then begin
                    case Step of
                        '1': Mine.UseRequestPage(true);
                        '0': Mine.UseRequestPage(false);
                        'X': Mine.Execute('');
                        'W': Mine.Print('');
                        'S': Mine.SaveAs('', ReportFormat::Xml, OutStr);
                        's': Log.Flag(Mine.SaveAs('', ReportFormat::Xml, OutStr));
                        'q': Log.Add(Mine.RunRequestPage());
                        'o': Mine.Run();
                        'U': Mine.RunModal();
                        'C': Clear(Mine);
                        'n': Report.RunModal(Report::"RST Page");
                        'f': Report.RunModal(Report::"RST Page", false, false);
                        't': Report.RunModal(Report::"RST Page", true, false);
                        'r': Report.Run(Report::"RST Page");
                        'g': Report.Run(Report::"RST Page", false, false);
                        'Q': Log.Add(Report.RunRequestPage(Report::"RST Page"));
                    end;
                    Log.Add(Step);
                    if Log.Getter() then
                        Log.Flag(Mine.UseRequestPage());
                end else begin
                    case Step of
                        '1': Rep.UseRequestPage(true);
                        '0': Rep.UseRequestPage(false);
                        'X': Rep.Execute('');
                        'W': Rep.Print('');
                        'S': Rep.SaveAs('', ReportFormat::Xml, OutStr);
                        's': Log.Flag(Rep.SaveAs('', ReportFormat::Xml, OutStr));
                        'q': Log.Add(Rep.RunRequestPage());
                        'o': Rep.Run();
                        'U': Rep.RunModal();
                        'C': Clear(Rep);
                        'n': Report.RunModal(Report::"RST Page");
                        'f': Report.RunModal(Report::"RST Page", false, false);
                        't': Report.RunModal(Report::"RST Page", true, false);
                        'r': Report.Run(Report::"RST Page");
                        'g': Report.Run(Report::"RST Page", false, false);
                        'Q': Log.Add(Report.RunRequestPage(Report::"RST Page"));
                    end;
                    Log.Add(Step);
                    if Log.Getter() then
                        Log.Flag(Rep.UseRequestPage());
                end;
        end;
    end;

    var
        Log: Codeunit "RST Log";
        Every: TextBuilder;
        Bad: Boolean;
}

codeunit 95021 "RST Proc Tests"
{
    Subtype = Test;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Test_1()
    begin
        Cell('o', '', 'T', false, 'ipH!B');
        Cell('o', '', '', true, 'ipH+oip+.');
        Cell('U', '', 'T', false, 'ipH!B');
        Cell('U', '', '', true, 'ipH+U+.');
        Cell('X', '', 'T', false, 'iprX.');
        Cell('X', '', '', true, 'iprX-.');
        Cell('W', '', 'T', false, 'iprW.');
        Cell('W', '', '', true, 'iprW-.');
        Cell('S', '', 'T', false, 'ip!Report 95011 is a processing-only report. Output cannot be r');
        Cell('S', '', '', true, 'ip!Report 95011 is a processing-only report. Output cannot be r+');
        Cell('s', '', 'T', false, 'ip-s.');
        Cell('s', '', '', true, 'ip-s+.');
        Cell('q', '', 'T', false, 'ipH!B');
        Cell('q', '', '', true, 'ipH+q+.');
        Cell('1o', '', 'T', false, 'ip1H!B');
        Cell('1o', '', '', true, 'ip1+H+oip+.');
        Cell('1U', '', 'T', false, 'ip1H!B');
        Cell('1U', '', '', true, 'ip1+H+U+.');
        Cell('1X', '', 'T', false, 'ip1rX.');
        Cell('1X', '', '', true, 'ip1+rX-.');
        Cell('1W', '', 'T', false, 'ip1rW.');
        Cell('1W', '', '', true, 'ip1+rW-.');
        Cell('1S', '', 'T', false, 'ip1!Report 95011 is a processing-only report. Output cannot be r');
        Cell('1S', '', '', true, 'ip1+!Report 95011 is a processing-only report. Output cannot be r+');
        Cell('1s', '', 'T', false, 'ip1-s.');
        Cell('1s', '', '', true, 'ip1+-s+.');
        Cell('1q', '', 'T', false, 'ip1H!B');
        Cell('1q', '', '', true, 'ip1+H+q+.');
        Cell('0o', '', 'T', false, 'ip0ro.');
        Cell('0o', '', '', true, 'ip0-roip+.');
        Cell('0U', '', 'T', false, 'ip0rU.');
        Cell('0U', '', '', true, 'ip0-rU-.');
        Cell('0X', '', 'T', false, 'ip0rX.');
        Cell('0X', '', '', true, 'ip0-rX-.');
        Cell('0W', '', 'T', false, 'ip0rW.');
        Cell('0W', '', '', true, 'ip0-rW-.');
        Cell('0S', '', 'T', false, 'ip0!Report 95011 is a processing-only report. Output cannot be r');
        Cell('0S', '', '', true, 'ip0-!Report 95011 is a processing-only report. Output cannot be r-');
        Cell('0s', '', 'T', false, 'ip0-s.');
        Cell('0s', '', '', true, 'ip0--s-.');
        Cell('0q', '', 'T', false, 'ip0H!B');
        Cell('0q', '', '', true, 'ip0-H+q+.');
        Cell('Xo', '', 'T', false, 'iprX!R');
        Cell('Xo', '', '', true, 'iprX-!Rip+');
        Cell('XU', '', 'T', false, 'iprX!R');
        Cell('XU', '', '', true, 'iprX-!Rip+');
        Cell('XX', '', 'T', false, 'iprX!R');
        Cell('XX', '', '', true, 'iprX-!R-');
        Cell('XW', '', 'T', false, 'iprX!R');
        Cell('XW', '', '', true, 'iprX-!R-');
        Cell('XS', '', 'T', false, 'iprX!Report 95011 is a processing-only report. Output cannot be r');
        Cell('XS', '', '', true, 'iprX-!Report 95011 is a processing-only report. Output cannot be r-');
        Cell('Xs', '', 'T', false, 'iprX-s.');
        Cell('Xs', '', '', true, 'iprX--s-.');
        Cell('Xq', '', 'T', false, 'iprXH!B');
        Cell('Xq', '', '', true, 'iprX-H+q+.');
        Cell('Wo', '', 'T', false, 'iprW!R');
        Cell('Wo', '', '', true, 'iprW-!Rip+');
        Cell('WU', '', 'T', false, 'iprW!R');
        Cell('WU', '', '', true, 'iprW-!Rip+');
        Cell('WX', '', 'T', false, 'iprW!R');
        Cell('WX', '', '', true, 'iprW-!R-');
        Cell('WW', '', 'T', false, 'iprW!R');
        Cell('WW', '', '', true, 'iprW-!R-');
        Cell('WS', '', 'T', false, 'iprW!Report 95011 is a processing-only report. Output cannot be r');
        Cell('WS', '', '', true, 'iprW-!Report 95011 is a processing-only report. Output cannot be r-');
        Cell('Ws', '', 'T', false, 'iprW-s.');
        Cell('Ws', '', '', true, 'iprW--s-.');
        Cell('Wq', '', 'T', false, 'iprWH!B');
        Cell('Wq', '', '', true, 'iprW-H+q+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Test_2()
    begin
        Cell('So', '', 'T', false, 'ip!Report 95011 is a processing-only report. Output cannot be rH!B');
        Cell('So', '', '', true, 'ip!Report 95011 is a processing-only report. Output cannot be r+H+oip+.');
        Cell('SU', '', 'T', false, 'ip!Report 95011 is a processing-only report. Output cannot be rH!B');
        Cell('SU', '', '', true, 'ip!Report 95011 is a processing-only report. Output cannot be r+H+U+.');
        Cell('SX', '', 'T', false, 'ip!Report 95011 is a processing-only report. Output cannot be rrX.');
        Cell('SX', '', '', true, 'ip!Report 95011 is a processing-only report. Output cannot be r+rX-.');
        Cell('SW', '', 'T', false, 'ip!Report 95011 is a processing-only report. Output cannot be rrW.');
        Cell('SW', '', '', true, 'ip!Report 95011 is a processing-only report. Output cannot be r+rW-.');
        Cell('SS', '', 'T', false, 'ip!Report 95011 is a processing-only report. Output cannot be r!Report 95011 is a processing-only report. Output cannot be r');
        Cell('SS', '', '', true, 'ip!Report 95011 is a processing-only report. Output cannot be r+!Report 95011 is a processing-only report. Output cannot be r+');
        Cell('Ss', '', 'T', false, 'ip!Report 95011 is a processing-only report. Output cannot be r-s.');
        Cell('Ss', '', '', true, 'ip!Report 95011 is a processing-only report. Output cannot be r+-s+.');
        Cell('Sq', '', 'T', false, 'ip!Report 95011 is a processing-only report. Output cannot be rH!B');
        Cell('Sq', '', '', true, 'ip!Report 95011 is a processing-only report. Output cannot be r+H+q+.');
        Cell('qo', '', 'T', false, 'ipHqH!B');
        Cell('qo', '', '', true, 'ipH+q+H+oip+.');
        Cell('qU', '', 'T', false, 'ipHqH!B');
        Cell('qU', '', '', true, 'ipH+q+H+U+.');
        Cell('qX', '', 'T', false, 'ipHqrX.');
        Cell('qX', '', '', true, 'ipH+q+rX-.');
        Cell('qW', '', 'T', false, 'ipHqrW.');
        Cell('qW', '', '', true, 'ipH+q+rW-.');
        Cell('qS', '', 'T', false, 'ipHq!Report 95011 is a processing-only report. Output cannot be r');
        Cell('qS', '', '', true, 'ipH+q+!Report 95011 is a processing-only report. Output cannot be r+');
        Cell('qs', '', 'T', false, 'ipHq-s.');
        Cell('qs', '', '', true, 'ipH+q+-s+.');
        Cell('qq', '', 'T', false, 'ipHqH!B');
        Cell('qq', '', '', true, 'ipH+q+H+q+.');
        Cell('oo', '', 'T', false, 'ipHoipH!B');
        Cell('oo', '', '', true, 'ipH+oip+H+oip+.');
        Cell('oU', '', 'T', false, 'ipHoipH!B');
        Cell('oU', '', '', true, 'ipH+oip+H+U+.');
        Cell('oX', '', 'T', false, 'ipHoiprX.');
        Cell('oX', '', '', true, 'ipH+oip+rX-.');
        Cell('oW', '', 'T', false, 'ipHoiprW.');
        Cell('oW', '', '', true, 'ipH+oip+rW-.');
        Cell('oS', '', 'T', false, 'ipHoip!Report 95011 is a processing-only report. Output cannot be r');
        Cell('oS', '', '', true, 'ipH+oip+!Report 95011 is a processing-only report. Output cannot be r+');
        Cell('os', '', 'T', false, 'ipHoip-s.');
        Cell('os', '', '', true, 'ipH+oip+-s+.');
        Cell('oq', '', 'T', false, 'ipHoipH!B');
        Cell('oq', '', '', true, 'ipH+oip+H+q+.');
        Cell('Uo', '', 'T', false, 'ipHUH!B');
        Cell('Uo', '', '', true, 'ipH+U+H+oip+.');
        Cell('UU', '', 'T', false, 'ipHUH!B');
        Cell('UU', '', '', true, 'ipH+U+H+U+.');
        Cell('UX', '', 'T', false, 'ipHUrX.');
        Cell('UX', '', '', true, 'ipH+U+rX-.');
        Cell('UW', '', 'T', false, 'ipHUrW.');
        Cell('UW', '', '', true, 'ipH+U+rW-.');
        Cell('US', '', 'T', false, 'ipHU!Report 95011 is a processing-only report. Output cannot be r');
        Cell('US', '', '', true, 'ipH+U+!Report 95011 is a processing-only report. Output cannot be r+');
        Cell('Us', '', 'T', false, 'ipHU-s.');
        Cell('Us', '', '', true, 'ipH+U+-s+.');
        Cell('Uq', '', 'T', false, 'ipHUH!B');
        Cell('Uq', '', '', true, 'ipH+U+H+q+.');
        Cell('Co', '', 'T', false, 'CipH!B');
        Cell('Co', '', '', true, 'Cip+H+oip+.');
        Cell('CU', '', 'T', false, 'CipH!B');
        Cell('CU', '', '', true, 'Cip+H+U+.');
        Cell('CX', '', 'T', false, 'CiprX.');
        Cell('CX', '', '', true, 'Cip+rX-.');
        Cell('CW', '', 'T', false, 'CiprW.');
        Cell('CW', '', '', true, 'Cip+rW-.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Handed_n_1()
    begin
        Cell('n', 'o', 'H', false, 'ipHH!B');
        Cell('n', 'o', '', true, 'ipH+H+oip+nip+.');
        Cell('n', 'U', 'H', false, 'ipHH!B');
        Cell('n', 'U', '', true, 'ipH+H+U+nip+.');
        Cell('n', 'X', 'H', false, 'ipHrXn.');
        Cell('n', 'X', '', true, 'ipH+rX-nip+.');
        Cell('n', 'W', 'H', false, 'ipHrWn.');
        Cell('n', 'W', '', true, 'ipH+rW-nip+.');
        Cell('n', 'S', 'H', false, 'ipH!Report 95011 is a processing-only report. Output cannot be r');
        Cell('n', 'S', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 's', 'H', false, 'ipH-sn.');
        Cell('n', 's', '', true, 'ipH+-s+nip+.');
        Cell('n', 'q', 'H', false, 'ipHH!B');
        Cell('n', 'q', '', true, 'ipH+H+q+nip+.');
        Cell('n', '1o', 'H', false, 'ipH1H!B');
        Cell('n', '1o', '', true, 'ipH+1+H+oip+nip+.');
        Cell('n', '1U', 'H', false, 'ipH1H!B');
        Cell('n', '1U', '', true, 'ipH+1+H+U+nip+.');
        Cell('n', '1X', 'H', false, 'ipH1rXn.');
        Cell('n', '1X', '', true, 'ipH+1+rX-nip+.');
        Cell('n', '1W', 'H', false, 'ipH1rWn.');
        Cell('n', '1W', '', true, 'ipH+1+rW-nip+.');
        Cell('n', '1S', 'H', false, 'ipH1!Report 95011 is a processing-only report. Output cannot be r');
        Cell('n', '1S', '', true, 'ipH+1+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', '1s', 'H', false, 'ipH1-sn.');
        Cell('n', '1s', '', true, 'ipH+1+-s+nip+.');
        Cell('n', '1q', 'H', false, 'ipH1H!B');
        Cell('n', '1q', '', true, 'ipH+1+H+q+nip+.');
        Cell('n', '0o', 'H', false, 'ipH0ron.');
        Cell('n', '0o', '', true, 'ipH+0-roip+nip+.');
        Cell('n', '0U', 'H', false, 'ipH0rUn.');
        Cell('n', '0U', '', true, 'ipH+0-rU-nip+.');
        Cell('n', '0X', 'H', false, 'ipH0rXn.');
        Cell('n', '0X', '', true, 'ipH+0-rX-nip+.');
        Cell('n', '0W', 'H', false, 'ipH0rWn.');
        Cell('n', '0W', '', true, 'ipH+0-rW-nip+.');
        Cell('n', '0S', 'H', false, 'ipH0!Report 95011 is a processing-only report. Output cannot be r');
        Cell('n', '0S', '', true, 'ipH+0-!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', '0s', 'H', false, 'ipH0-sn.');
        Cell('n', '0s', '', true, 'ipH+0--s-nip+.');
        Cell('n', '0q', 'H', false, 'ipH0H!B');
        Cell('n', '0q', '', true, 'ipH+0-H+q+nip+.');
        Cell('n', 'Xo', 'H', false, 'ipHrX!R');
        Cell('n', 'Xo', '', true, 'ipH+rX-!Rip+');
        Cell('n', 'XU', 'H', false, 'ipHrX!R');
        Cell('n', 'XU', '', true, 'ipH+rX-!Rip+');
        Cell('n', 'XX', 'H', false, 'ipHrX!R');
        Cell('n', 'XX', '', true, 'ipH+rX-!Rip+');
        Cell('n', 'XW', 'H', false, 'ipHrX!R');
        Cell('n', 'XW', '', true, 'ipH+rX-!Rip+');
        Cell('n', 'XS', 'H', false, 'ipHrX!Report 95011 is a processing-only report. Output cannot be r');
        Cell('n', 'XS', '', true, 'ipH+rX-!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'Xs', 'H', false, 'ipHrX-sn.');
        Cell('n', 'Xs', '', true, 'ipH+rX--s-nip+.');
        Cell('n', 'Xq', 'H', false, 'ipHrXH!B');
        Cell('n', 'Xq', '', true, 'ipH+rX-H+q+nip+.');
        Cell('n', 'Wo', 'H', false, 'ipHrW!R');
        Cell('n', 'Wo', '', true, 'ipH+rW-!Rip+');
        Cell('n', 'WU', 'H', false, 'ipHrW!R');
        Cell('n', 'WU', '', true, 'ipH+rW-!Rip+');
        Cell('n', 'WX', 'H', false, 'ipHrW!R');
        Cell('n', 'WX', '', true, 'ipH+rW-!Rip+');
        Cell('n', 'WW', 'H', false, 'ipHrW!R');
        Cell('n', 'WW', '', true, 'ipH+rW-!Rip+');
        Cell('n', 'WS', 'H', false, 'ipHrW!Report 95011 is a processing-only report. Output cannot be r');
        Cell('n', 'WS', '', true, 'ipH+rW-!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'Ws', 'H', false, 'ipHrW-sn.');
        Cell('n', 'Ws', '', true, 'ipH+rW--s-nip+.');
        Cell('n', 'Wq', 'H', false, 'ipHrWH!B');
        Cell('n', 'Wq', '', true, 'ipH+rW-H+q+nip+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Handed_n_2()
    begin
        Cell('n', 'So', 'H', false, 'ipH!Report 95011 is a processing-only report. Output cannot be r');
        Cell('n', 'So', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'SU', 'H', false, 'ipH!Report 95011 is a processing-only report. Output cannot be r');
        Cell('n', 'SU', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'SX', 'H', false, 'ipH!Report 95011 is a processing-only report. Output cannot be r');
        Cell('n', 'SX', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'SW', 'H', false, 'ipH!Report 95011 is a processing-only report. Output cannot be r');
        Cell('n', 'SW', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'SS', 'H', false, 'ipH!Report 95011 is a processing-only report. Output cannot be r');
        Cell('n', 'SS', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'Ss', 'H', false, 'ipH!Report 95011 is a processing-only report. Output cannot be r');
        Cell('n', 'Ss', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'Sq', 'H', false, 'ipH!Report 95011 is a processing-only report. Output cannot be r');
        Cell('n', 'Sq', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'qo', 'H', false, 'ipHHqH!B');
        Cell('n', 'qo', '', true, 'ipH+H+q+H+oip+nip+.');
        Cell('n', 'qU', 'H', false, 'ipHHqH!B');
        Cell('n', 'qU', '', true, 'ipH+H+q+H+U+nip+.');
        Cell('n', 'qX', 'H', false, 'ipHHqrXn.');
        Cell('n', 'qX', '', true, 'ipH+H+q+rX-nip+.');
        Cell('n', 'qW', 'H', false, 'ipHHqrWn.');
        Cell('n', 'qW', '', true, 'ipH+H+q+rW-nip+.');
        Cell('n', 'qS', 'H', false, 'ipHHq!Report 95011 is a processing-only report. Output cannot be r');
        Cell('n', 'qS', '', true, 'ipH+H+q+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'qs', 'H', false, 'ipHHq-sn.');
        Cell('n', 'qs', '', true, 'ipH+H+q+-s+nip+.');
        Cell('n', 'qq', 'H', false, 'ipHHqH!B');
        Cell('n', 'qq', '', true, 'ipH+H+q+H+q+nip+.');
        Cell('n', 'oo', 'H', false, 'ipHHoipH!B');
        Cell('n', 'oo', '', true, 'ipH+H+oip+H+oip+nip+.');
        Cell('n', 'oU', 'H', false, 'ipHHoipH!B');
        Cell('n', 'oU', '', true, 'ipH+H+oip+H+U+nip+.');
        Cell('n', 'oX', 'H', false, 'ipHHoiprXn.');
        Cell('n', 'oX', '', true, 'ipH+H+oip+rX-nip+.');
        Cell('n', 'oW', 'H', false, 'ipHHoiprWn.');
        Cell('n', 'oW', '', true, 'ipH+H+oip+rW-nip+.');
        Cell('n', 'oS', 'H', false, 'ipHHoip!Report 95011 is a processing-only report. Output cannot be r');
        Cell('n', 'oS', '', true, 'ipH+H+oip+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'os', 'H', false, 'ipHHoip-sn.');
        Cell('n', 'os', '', true, 'ipH+H+oip+-s+nip+.');
        Cell('n', 'oq', 'H', false, 'ipHHoipH!B');
        Cell('n', 'oq', '', true, 'ipH+H+oip+H+q+nip+.');
        Cell('n', 'Uo', 'H', false, 'ipHHUH!B');
        Cell('n', 'Uo', '', true, 'ipH+H+U+H+oip+nip+.');
        Cell('n', 'UU', 'H', false, 'ipHHUH!B');
        Cell('n', 'UU', '', true, 'ipH+H+U+H+U+nip+.');
        Cell('n', 'UX', 'H', false, 'ipHHUrXn.');
        Cell('n', 'UX', '', true, 'ipH+H+U+rX-nip+.');
        Cell('n', 'UW', 'H', false, 'ipHHUrWn.');
        Cell('n', 'UW', '', true, 'ipH+H+U+rW-nip+.');
        Cell('n', 'US', 'H', false, 'ipHHU!Report 95011 is a processing-only report. Output cannot be r');
        Cell('n', 'US', '', true, 'ipH+H+U+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'Us', 'H', false, 'ipHHU-sn.');
        Cell('n', 'Us', '', true, 'ipH+H+U+-s+nip+.');
        Cell('n', 'Uq', 'H', false, 'ipHHUH!B');
        Cell('n', 'Uq', '', true, 'ipH+H+U+H+q+nip+.');
        Cell('n', 'Co', 'H', false, 'ipHCipH!B');
        Cell('n', 'Co', '', true, 'ipH+Cip+H+oip+nip+.');
        Cell('n', 'CU', 'H', false, 'ipHCipH!B');
        Cell('n', 'CU', '', true, 'ipH+Cip+H+U+nip+.');
        Cell('n', 'CX', 'H', false, 'ipHCiprXn.');
        Cell('n', 'CX', '', true, 'ipH+Cip+rX-nip+.');
        Cell('n', 'CW', 'H', false, 'ipHCiprWn.');
        Cell('n', 'CW', '', true, 'ipH+Cip+rW-nip+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Second_n_1()
    begin
        Cell('n', '>o', 'H', false, 'ipHipH!B');
        Cell('n', '>o', '', true, 'ipH+ipH+oip+nip+.');
        Cell('n', '>U', 'H', false, 'ipHipH!B');
        Cell('n', '>U', '', true, 'ipH+ipH+U+nip+.');
        Cell('n', '>X', 'H', false, 'ipHiprXn.');
        Cell('n', '>X', '', true, 'ipH+iprX-nip+.');
        Cell('n', '>W', 'H', false, 'ipHiprWn.');
        Cell('n', '>W', '', true, 'ipH+iprW-nip+.');
        Cell('n', '>S', 'H', false, 'ipHip!Report 95011 is a processing-only report. Output cannot be r');
        Cell('n', '>S', '', true, 'ipH+ip!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', '>s', 'H', false, 'ipHip-sn.');
        Cell('n', '>s', '', true, 'ipH+ip-s+nip+.');
        Cell('n', '>q', 'H', false, 'ipHipH!B');
        Cell('n', '>q', '', true, 'ipH+ipH+q+nip+.');
        Cell('n', '>1o', 'H', false, 'ipHip1H!B');
        Cell('n', '>1o', '', true, 'ipH+ip1+H+oip+nip+.');
        Cell('n', '>1U', 'H', false, 'ipHip1H!B');
        Cell('n', '>1U', '', true, 'ipH+ip1+H+U+nip+.');
        Cell('n', '>1X', 'H', false, 'ipHip1rXn.');
        Cell('n', '>1X', '', true, 'ipH+ip1+rX-nip+.');
        Cell('n', '>1W', 'H', false, 'ipHip1rWn.');
        Cell('n', '>1W', '', true, 'ipH+ip1+rW-nip+.');
        Cell('n', '>1S', 'H', false, 'ipHip1!Report 95011 is a processing-only report. Output cannot be r');
        Cell('n', '>1S', '', true, 'ipH+ip1+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', '>1s', 'H', false, 'ipHip1-sn.');
        Cell('n', '>1s', '', true, 'ipH+ip1+-s+nip+.');
        Cell('n', '>1q', 'H', false, 'ipHip1H!B');
        Cell('n', '>1q', '', true, 'ipH+ip1+H+q+nip+.');
        Cell('n', '>0o', 'H', false, 'ipHip0ron.');
        Cell('n', '>0o', '', true, 'ipH+ip0-roip+nip+.');
        Cell('n', '>0U', 'H', false, 'ipHip0rUn.');
        Cell('n', '>0U', '', true, 'ipH+ip0-rU-nip+.');
        Cell('n', '>0X', 'H', false, 'ipHip0rXn.');
        Cell('n', '>0X', '', true, 'ipH+ip0-rX-nip+.');
        Cell('n', '>0W', 'H', false, 'ipHip0rWn.');
        Cell('n', '>0W', '', true, 'ipH+ip0-rW-nip+.');
        Cell('n', '>0S', 'H', false, 'ipHip0!Report 95011 is a processing-only report. Output cannot be r');
        Cell('n', '>0S', '', true, 'ipH+ip0-!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', '>0s', 'H', false, 'ipHip0-sn.');
        Cell('n', '>0s', '', true, 'ipH+ip0--s-nip+.');
        Cell('n', '>0q', 'H', false, 'ipHip0H!B');
        Cell('n', '>0q', '', true, 'ipH+ip0-H+q+nip+.');
        Cell('n', '>Xo', 'H', false, 'ipHiprX!R');
        Cell('n', '>Xo', '', true, 'ipH+iprX-!Rip+');
        Cell('n', '>XU', 'H', false, 'ipHiprX!R');
        Cell('n', '>XU', '', true, 'ipH+iprX-!Rip+');
        Cell('n', '>XX', 'H', false, 'ipHiprX!R');
        Cell('n', '>XX', '', true, 'ipH+iprX-!Rip+');
        Cell('n', '>XW', 'H', false, 'ipHiprX!R');
        Cell('n', '>XW', '', true, 'ipH+iprX-!Rip+');
        Cell('n', '>XS', 'H', false, 'ipHiprX!Report 95011 is a processing-only report. Output cannot be r');
        Cell('n', '>XS', '', true, 'ipH+iprX-!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', '>Xs', 'H', false, 'ipHiprX-sn.');
        Cell('n', '>Xs', '', true, 'ipH+iprX--s-nip+.');
        Cell('n', '>Xq', 'H', false, 'ipHiprXH!B');
        Cell('n', '>Xq', '', true, 'ipH+iprX-H+q+nip+.');
        Cell('n', '>Wo', 'H', false, 'ipHiprW!R');
        Cell('n', '>Wo', '', true, 'ipH+iprW-!Rip+');
        Cell('n', '>WU', 'H', false, 'ipHiprW!R');
        Cell('n', '>WU', '', true, 'ipH+iprW-!Rip+');
        Cell('n', '>WX', 'H', false, 'ipHiprW!R');
        Cell('n', '>WX', '', true, 'ipH+iprW-!Rip+');
        Cell('n', '>WW', 'H', false, 'ipHiprW!R');
        Cell('n', '>WW', '', true, 'ipH+iprW-!Rip+');
        Cell('n', '>WS', 'H', false, 'ipHiprW!Report 95011 is a processing-only report. Output cannot be r');
        Cell('n', '>WS', '', true, 'ipH+iprW-!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', '>Ws', 'H', false, 'ipHiprW-sn.');
        Cell('n', '>Ws', '', true, 'ipH+iprW--s-nip+.');
        Cell('n', '>Wq', 'H', false, 'ipHiprWH!B');
        Cell('n', '>Wq', '', true, 'ipH+iprW-H+q+nip+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Second_n_2()
    begin
        Cell('n', '>So', 'H', false, 'ipHip!Report 95011 is a processing-only report. Output cannot be r');
        Cell('n', '>So', '', true, 'ipH+ip!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', '>SU', 'H', false, 'ipHip!Report 95011 is a processing-only report. Output cannot be r');
        Cell('n', '>SU', '', true, 'ipH+ip!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', '>SX', 'H', false, 'ipHip!Report 95011 is a processing-only report. Output cannot be r');
        Cell('n', '>SX', '', true, 'ipH+ip!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', '>SW', 'H', false, 'ipHip!Report 95011 is a processing-only report. Output cannot be r');
        Cell('n', '>SW', '', true, 'ipH+ip!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', '>SS', 'H', false, 'ipHip!Report 95011 is a processing-only report. Output cannot be r');
        Cell('n', '>SS', '', true, 'ipH+ip!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', '>Ss', 'H', false, 'ipHip!Report 95011 is a processing-only report. Output cannot be r');
        Cell('n', '>Ss', '', true, 'ipH+ip!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', '>Sq', 'H', false, 'ipHip!Report 95011 is a processing-only report. Output cannot be r');
        Cell('n', '>Sq', '', true, 'ipH+ip!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', '>qo', 'H', false, 'ipHipHqH!B');
        Cell('n', '>qo', '', true, 'ipH+ipH+q+H+oip+nip+.');
        Cell('n', '>qU', 'H', false, 'ipHipHqH!B');
        Cell('n', '>qU', '', true, 'ipH+ipH+q+H+U+nip+.');
        Cell('n', '>qX', 'H', false, 'ipHipHqrXn.');
        Cell('n', '>qX', '', true, 'ipH+ipH+q+rX-nip+.');
        Cell('n', '>qW', 'H', false, 'ipHipHqrWn.');
        Cell('n', '>qW', '', true, 'ipH+ipH+q+rW-nip+.');
        Cell('n', '>qS', 'H', false, 'ipHipHq!Report 95011 is a processing-only report. Output cannot be r');
        Cell('n', '>qS', '', true, 'ipH+ipH+q+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', '>qs', 'H', false, 'ipHipHq-sn.');
        Cell('n', '>qs', '', true, 'ipH+ipH+q+-s+nip+.');
        Cell('n', '>qq', 'H', false, 'ipHipHqH!B');
        Cell('n', '>qq', '', true, 'ipH+ipH+q+H+q+nip+.');
        Cell('n', '>oo', 'H', false, 'ipHipHoipH!B');
        Cell('n', '>oo', '', true, 'ipH+ipH+oip+H+oip+nip+.');
        Cell('n', '>oU', 'H', false, 'ipHipHoipH!B');
        Cell('n', '>oU', '', true, 'ipH+ipH+oip+H+U+nip+.');
        Cell('n', '>oX', 'H', false, 'ipHipHoiprXn.');
        Cell('n', '>oX', '', true, 'ipH+ipH+oip+rX-nip+.');
        Cell('n', '>oW', 'H', false, 'ipHipHoiprWn.');
        Cell('n', '>oW', '', true, 'ipH+ipH+oip+rW-nip+.');
        Cell('n', '>oS', 'H', false, 'ipHipHoip!Report 95011 is a processing-only report. Output cannot be r');
        Cell('n', '>oS', '', true, 'ipH+ipH+oip+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', '>os', 'H', false, 'ipHipHoip-sn.');
        Cell('n', '>os', '', true, 'ipH+ipH+oip+-s+nip+.');
        Cell('n', '>oq', 'H', false, 'ipHipHoipH!B');
        Cell('n', '>oq', '', true, 'ipH+ipH+oip+H+q+nip+.');
        Cell('n', '>Uo', 'H', false, 'ipHipHUH!B');
        Cell('n', '>Uo', '', true, 'ipH+ipH+U+H+oip+nip+.');
        Cell('n', '>UU', 'H', false, 'ipHipHUH!B');
        Cell('n', '>UU', '', true, 'ipH+ipH+U+H+U+nip+.');
        Cell('n', '>UX', 'H', false, 'ipHipHUrXn.');
        Cell('n', '>UX', '', true, 'ipH+ipH+U+rX-nip+.');
        Cell('n', '>UW', 'H', false, 'ipHipHUrWn.');
        Cell('n', '>UW', '', true, 'ipH+ipH+U+rW-nip+.');
        Cell('n', '>US', 'H', false, 'ipHipHU!Report 95011 is a processing-only report. Output cannot be r');
        Cell('n', '>US', '', true, 'ipH+ipH+U+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', '>Us', 'H', false, 'ipHipHU-sn.');
        Cell('n', '>Us', '', true, 'ipH+ipH+U+-s+nip+.');
        Cell('n', '>Uq', 'H', false, 'ipHipHUH!B');
        Cell('n', '>Uq', '', true, 'ipH+ipH+U+H+q+nip+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Entry_1()
    begin
        Cell('t', 'o', 'H', false, 'ipHH!B');
        Cell('t', 'o', '', true, 'ipH+H+oip+tip+.');
        Cell('t', 'U', 'H', false, 'ipHH!B');
        Cell('t', 'U', '', true, 'ipH+H+U+tip+.');
        Cell('t', 'Xo', 'H', false, 'ipHrX!R');
        Cell('t', 'Xo', '', true, 'ipH+rX-!Rip+');
        Cell('t', 'XU', 'H', false, 'ipHrX!R');
        Cell('t', 'XU', '', true, 'ipH+rX-!Rip+');
        Cell('t', 'Wo', 'H', false, 'ipHrW!R');
        Cell('t', 'Wo', '', true, 'ipH+rW-!Rip+');
        Cell('t', 'WU', 'H', false, 'ipHrW!R');
        Cell('t', 'WU', '', true, 'ipH+rW-!Rip+');
        Cell('t', 'So', 'H', false, 'ipH!Report 95011 is a processing-only report. Output cannot be r');
        Cell('t', 'So', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('t', 'SU', 'H', false, 'ipH!Report 95011 is a processing-only report. Output cannot be r');
        Cell('t', 'SU', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('t', 'qo', 'H', false, 'ipHHqH!B');
        Cell('t', 'qo', '', true, 'ipH+H+q+H+oip+tip+.');
        Cell('t', 'qU', 'H', false, 'ipHHqH!B');
        Cell('t', 'qU', '', true, 'ipH+H+q+H+U+tip+.');
        Cell('t', 'oo', 'H', false, 'ipHHoipH!B');
        Cell('t', 'oo', '', true, 'ipH+H+oip+H+oip+tip+.');
        Cell('t', 'oU', 'H', false, 'ipHHoipH!B');
        Cell('t', 'oU', '', true, 'ipH+H+oip+H+U+tip+.');
        Cell('t', 'Uo', 'H', false, 'ipHHUH!B');
        Cell('t', 'Uo', '', true, 'ipH+H+U+H+oip+tip+.');
        Cell('t', 'UU', 'H', false, 'ipHHUH!B');
        Cell('t', 'UU', '', true, 'ipH+H+U+H+U+tip+.');
        Cell('U', 'o', 'H', false, 'ipHH!B');
        Cell('U', 'o', '', true, 'ipH+H+oip+U+.');
        Cell('U', 'U', 'H', false, 'ipHH!B');
        Cell('U', 'U', '', true, 'ipH+H+U+U+.');
        Cell('U', 'Xo', 'H', false, 'ipHrX!R');
        Cell('U', 'Xo', '', true, 'ipH+rX-!Rip+');
        Cell('U', 'XU', 'H', false, 'ipHrX!R');
        Cell('U', 'XU', '', true, 'ipH+rX-!Rip+');
        Cell('U', 'Wo', 'H', false, 'ipHrW!R');
        Cell('U', 'Wo', '', true, 'ipH+rW-!Rip+');
        Cell('U', 'WU', 'H', false, 'ipHrW!R');
        Cell('U', 'WU', '', true, 'ipH+rW-!Rip+');
        Cell('U', 'So', 'H', false, 'ipH!Report 95011 is a processing-only report. Output cannot be r');
        Cell('U', 'So', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('U', 'SU', 'H', false, 'ipH!Report 95011 is a processing-only report. Output cannot be r');
        Cell('U', 'SU', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('U', 'qo', 'H', false, 'ipHHqH!B');
        Cell('U', 'qo', '', true, 'ipH+H+q+H+oip+U+.');
        Cell('U', 'qU', 'H', false, 'ipHHqH!B');
        Cell('U', 'qU', '', true, 'ipH+H+q+H+U+U+.');
        Cell('U', 'oo', 'H', false, 'ipHHoipH!B');
        Cell('U', 'oo', '', true, 'ipH+H+oip+H+oip+U+.');
        Cell('U', 'oU', 'H', false, 'ipHHoipH!B');
        Cell('U', 'oU', '', true, 'ipH+H+oip+H+U+U+.');
        Cell('U', 'Uo', 'H', false, 'ipHHUH!B');
        Cell('U', 'Uo', '', true, 'ipH+H+U+H+oip+U+.');
        Cell('U', 'UU', 'H', false, 'ipHHUH!B');
        Cell('U', 'UU', '', true, 'ipH+H+U+H+U+U+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Entry_2()
    begin
        Cell('1U', 'o', 'H', false, 'ip1HH!B');
        Cell('1U', 'o', '', true, 'ip1+H+H+oip+U+.');
        Cell('1U', 'U', 'H', false, 'ip1HH!B');
        Cell('1U', 'U', '', true, 'ip1+H+H+U+U+.');
        Cell('1U', 'Xo', 'H', false, 'ip1HrX!R');
        Cell('1U', 'Xo', '', true, 'ip1+H+rX-!Rip+');
        Cell('1U', 'XU', 'H', false, 'ip1HrX!R');
        Cell('1U', 'XU', '', true, 'ip1+H+rX-!Rip+');
        Cell('1U', 'Wo', 'H', false, 'ip1HrW!R');
        Cell('1U', 'Wo', '', true, 'ip1+H+rW-!Rip+');
        Cell('1U', 'WU', 'H', false, 'ip1HrW!R');
        Cell('1U', 'WU', '', true, 'ip1+H+rW-!Rip+');
        Cell('1U', 'So', 'H', false, 'ip1H!Report 95011 is a processing-only report. Output cannot be r');
        Cell('1U', 'So', '', true, 'ip1+H+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('1U', 'SU', 'H', false, 'ip1H!Report 95011 is a processing-only report. Output cannot be r');
        Cell('1U', 'SU', '', true, 'ip1+H+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('1U', 'qo', 'H', false, 'ip1HHqH!B');
        Cell('1U', 'qo', '', true, 'ip1+H+H+q+H+oip+U+.');
        Cell('1U', 'qU', 'H', false, 'ip1HHqH!B');
        Cell('1U', 'qU', '', true, 'ip1+H+H+q+H+U+U+.');
        Cell('1U', 'oo', 'H', false, 'ip1HHoipH!B');
        Cell('1U', 'oo', '', true, 'ip1+H+H+oip+H+oip+U+.');
        Cell('1U', 'oU', 'H', false, 'ip1HHoipH!B');
        Cell('1U', 'oU', '', true, 'ip1+H+H+oip+H+U+U+.');
        Cell('1U', 'Uo', 'H', false, 'ip1HHUH!B');
        Cell('1U', 'Uo', '', true, 'ip1+H+H+U+H+oip+U+.');
        Cell('1U', 'UU', 'H', false, 'ip1HHUH!B');
        Cell('1U', 'UU', '', true, 'ip1+H+H+U+H+U+U+.');
        Cell('r', 'o', 'H', false, 'ipHH!B');
        Cell('r', 'o', '', true, 'ipH+H+oip+rip+.');
        Cell('r', 'U', 'H', false, 'ipHH!B');
        Cell('r', 'U', '', true, 'ipH+H+U+rip+.');
        Cell('r', 'Xo', 'H', false, 'ipHrX!R');
        Cell('r', 'Xo', '', true, 'ipH+rX-!Rip+');
        Cell('r', 'XU', 'H', false, 'ipHrX!R');
        Cell('r', 'XU', '', true, 'ipH+rX-!Rip+');
        Cell('r', 'Wo', 'H', false, 'ipHrW!R');
        Cell('r', 'Wo', '', true, 'ipH+rW-!Rip+');
        Cell('r', 'WU', 'H', false, 'ipHrW!R');
        Cell('r', 'WU', '', true, 'ipH+rW-!Rip+');
        Cell('r', 'So', 'H', false, 'ipH!Report 95011 is a processing-only report. Output cannot be r');
        Cell('r', 'So', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('r', 'SU', 'H', false, 'ipH!Report 95011 is a processing-only report. Output cannot be r');
        Cell('r', 'SU', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('r', 'qo', 'H', false, 'ipHHqH!B');
        Cell('r', 'qo', '', true, 'ipH+H+q+H+oip+rip+.');
        Cell('r', 'qU', 'H', false, 'ipHHqH!B');
        Cell('r', 'qU', '', true, 'ipH+H+q+H+U+rip+.');
        Cell('r', 'oo', 'H', false, 'ipHHoipH!B');
        Cell('r', 'oo', '', true, 'ipH+H+oip+H+oip+rip+.');
        Cell('r', 'oU', 'H', false, 'ipHHoipH!B');
        Cell('r', 'oU', '', true, 'ipH+H+oip+H+U+rip+.');
        Cell('r', 'Uo', 'H', false, 'ipHHUH!B');
        Cell('r', 'Uo', '', true, 'ipH+H+U+H+oip+rip+.');
        Cell('r', 'UU', 'H', false, 'ipHHUH!B');
        Cell('r', 'UU', '', true, 'ipH+H+U+H+U+rip+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Entry_3()
    begin
        Cell('o', 'o', 'H', false, 'ipHH!B');
        Cell('o', 'o', '', true, 'ipH+H+oip+oip+.');
        Cell('o', 'U', 'H', false, 'ipHH!B');
        Cell('o', 'U', '', true, 'ipH+H+U+oip+.');
        Cell('o', 'Xo', 'H', false, 'ipHrX!R');
        Cell('o', 'Xo', '', true, 'ipH+rX-!Rip+');
        Cell('o', 'XU', 'H', false, 'ipHrX!R');
        Cell('o', 'XU', '', true, 'ipH+rX-!Rip+');
        Cell('o', 'Wo', 'H', false, 'ipHrW!R');
        Cell('o', 'Wo', '', true, 'ipH+rW-!Rip+');
        Cell('o', 'WU', 'H', false, 'ipHrW!R');
        Cell('o', 'WU', '', true, 'ipH+rW-!Rip+');
        Cell('o', 'So', 'H', false, 'ipH!Report 95011 is a processing-only report. Output cannot be r');
        Cell('o', 'So', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('o', 'SU', 'H', false, 'ipH!Report 95011 is a processing-only report. Output cannot be r');
        Cell('o', 'SU', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('o', 'qo', 'H', false, 'ipHHqH!B');
        Cell('o', 'qo', '', true, 'ipH+H+q+H+oip+oip+.');
        Cell('o', 'qU', 'H', false, 'ipHHqH!B');
        Cell('o', 'qU', '', true, 'ipH+H+q+H+U+oip+.');
        Cell('o', 'oo', 'H', false, 'ipHHoipH!B');
        Cell('o', 'oo', '', true, 'ipH+H+oip+H+oip+oip+.');
        Cell('o', 'oU', 'H', false, 'ipHHoipH!B');
        Cell('o', 'oU', '', true, 'ipH+H+oip+H+U+oip+.');
        Cell('o', 'Uo', 'H', false, 'ipHHUH!B');
        Cell('o', 'Uo', '', true, 'ipH+H+U+H+oip+oip+.');
        Cell('o', 'UU', 'H', false, 'ipHHUH!B');
        Cell('o', 'UU', '', true, 'ipH+H+U+H+U+oip+.');
        Cell('1o', 'o', 'H', false, 'ip1HH!B');
        Cell('1o', 'o', '', true, 'ip1+H+H+oip+oip+.');
        Cell('1o', 'U', 'H', false, 'ip1HH!B');
        Cell('1o', 'U', '', true, 'ip1+H+H+U+oip+.');
        Cell('1o', 'Xo', 'H', false, 'ip1HrX!R');
        Cell('1o', 'Xo', '', true, 'ip1+H+rX-!Rip+');
        Cell('1o', 'XU', 'H', false, 'ip1HrX!R');
        Cell('1o', 'XU', '', true, 'ip1+H+rX-!Rip+');
        Cell('1o', 'Wo', 'H', false, 'ip1HrW!R');
        Cell('1o', 'Wo', '', true, 'ip1+H+rW-!Rip+');
        Cell('1o', 'WU', 'H', false, 'ip1HrW!R');
        Cell('1o', 'WU', '', true, 'ip1+H+rW-!Rip+');
        Cell('1o', 'So', 'H', false, 'ip1H!Report 95011 is a processing-only report. Output cannot be r');
        Cell('1o', 'So', '', true, 'ip1+H+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('1o', 'SU', 'H', false, 'ip1H!Report 95011 is a processing-only report. Output cannot be r');
        Cell('1o', 'SU', '', true, 'ip1+H+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('1o', 'qo', 'H', false, 'ip1HHqH!B');
        Cell('1o', 'qo', '', true, 'ip1+H+H+q+H+oip+oip+.');
        Cell('1o', 'qU', 'H', false, 'ip1HHqH!B');
        Cell('1o', 'qU', '', true, 'ip1+H+H+q+H+U+oip+.');
        Cell('1o', 'oo', 'H', false, 'ip1HHoipH!B');
        Cell('1o', 'oo', '', true, 'ip1+H+H+oip+H+oip+oip+.');
        Cell('1o', 'oU', 'H', false, 'ip1HHoipH!B');
        Cell('1o', 'oU', '', true, 'ip1+H+H+oip+H+U+oip+.');
        Cell('1o', 'Uo', 'H', false, 'ip1HHUH!B');
        Cell('1o', 'Uo', '', true, 'ip1+H+H+U+H+oip+oip+.');
        Cell('1o', 'UU', 'H', false, 'ip1HHUH!B');
        Cell('1o', 'UU', '', true, 'ip1+H+H+U+H+U+oip+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Entry_4()
    begin
        Cell('Q', 'o', 'H', false, 'ipHH!B');
        Cell('Q', 'o', '', true, 'ipH+H+oip+Qip+.');
        Cell('Q', 'U', 'H', false, 'ipHH!B');
        Cell('Q', 'U', '', true, 'ipH+H+U+Qip+.');
        Cell('Q', 'Xo', 'H', false, 'ipHrX!R');
        Cell('Q', 'Xo', '', true, 'ipH+rX-!Rip+');
        Cell('Q', 'XU', 'H', false, 'ipHrX!R');
        Cell('Q', 'XU', '', true, 'ipH+rX-!Rip+');
        Cell('Q', 'Wo', 'H', false, 'ipHrW!R');
        Cell('Q', 'Wo', '', true, 'ipH+rW-!Rip+');
        Cell('Q', 'WU', 'H', false, 'ipHrW!R');
        Cell('Q', 'WU', '', true, 'ipH+rW-!Rip+');
        Cell('Q', 'So', 'H', false, 'ipH!Report 95011 is a processing-only report. Output cannot be r');
        Cell('Q', 'So', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('Q', 'SU', 'H', false, 'ipH!Report 95011 is a processing-only report. Output cannot be r');
        Cell('Q', 'SU', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('Q', 'qo', 'H', false, 'ipHHqH!B');
        Cell('Q', 'qo', '', true, 'ipH+H+q+H+oip+Qip+.');
        Cell('Q', 'qU', 'H', false, 'ipHHqH!B');
        Cell('Q', 'qU', '', true, 'ipH+H+q+H+U+Qip+.');
        Cell('Q', 'oo', 'H', false, 'ipHHoipH!B');
        Cell('Q', 'oo', '', true, 'ipH+H+oip+H+oip+Qip+.');
        Cell('Q', 'oU', 'H', false, 'ipHHoipH!B');
        Cell('Q', 'oU', '', true, 'ipH+H+oip+H+U+Qip+.');
        Cell('Q', 'Uo', 'H', false, 'ipHHUH!B');
        Cell('Q', 'Uo', '', true, 'ipH+H+U+H+oip+Qip+.');
        Cell('Q', 'UU', 'H', false, 'ipHHUH!B');
        Cell('Q', 'UU', '', true, 'ipH+H+U+H+U+Qip+.');
        Cell('q', 'o', 'H', false, 'ipHH!B');
        Cell('q', 'o', '', true, 'ipH+H+oip+q+.');
        Cell('q', 'U', 'H', false, 'ipHH!B');
        Cell('q', 'U', '', true, 'ipH+H+U+q+.');
        Cell('q', 'Xo', 'H', false, 'ipHrX!R');
        Cell('q', 'Xo', '', true, 'ipH+rX-!R-');
        Cell('q', 'XU', 'H', false, 'ipHrX!R');
        Cell('q', 'XU', '', true, 'ipH+rX-!R-');
        Cell('q', 'Wo', 'H', false, 'ipHrW!R');
        Cell('q', 'Wo', '', true, 'ipH+rW-!R-');
        Cell('q', 'WU', 'H', false, 'ipHrW!R');
        Cell('q', 'WU', '', true, 'ipH+rW-!R-');
        Cell('q', 'So', 'H', false, 'ipH!Report 95011 is a processing-only report. Output cannot be r');
        Cell('q', 'So', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be r+');
        Cell('q', 'SU', 'H', false, 'ipH!Report 95011 is a processing-only report. Output cannot be r');
        Cell('q', 'SU', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be r+');
        Cell('q', 'qo', 'H', false, 'ipHHqH!B');
        Cell('q', 'qo', '', true, 'ipH+H+q+H+oip+q+.');
        Cell('q', 'qU', 'H', false, 'ipHHqH!B');
        Cell('q', 'qU', '', true, 'ipH+H+q+H+U+q+.');
        Cell('q', 'oo', 'H', false, 'ipHHoipH!B');
        Cell('q', 'oo', '', true, 'ipH+H+oip+H+oip+q+.');
        Cell('q', 'oU', 'H', false, 'ipHHoipH!B');
        Cell('q', 'oU', '', true, 'ipH+H+oip+H+U+q+.');
        Cell('q', 'Uo', 'H', false, 'ipHHUH!B');
        Cell('q', 'Uo', '', true, 'ipH+H+U+H+oip+q+.');
        Cell('q', 'UU', 'H', false, 'ipHHUH!B');
        Cell('q', 'UU', '', true, 'ipH+H+U+H+U+q+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Back_1()
    begin
        Cell('Uo', 'S', 'T', false, 'ipH!Report 95011 is a processing-only report. Output cannot be ripH!B');
        Cell('Uo', 'S', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+H+oip+.');
        Cell('UU', 'S', 'T', false, 'ipH!Report 95011 is a processing-only report. Output cannot be ripH!B');
        Cell('UU', 'S', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+H+U+.');
        Cell('UX', 'S', 'T', false, 'ipH!Report 95011 is a processing-only report. Output cannot be riprX.');
        Cell('UX', 'S', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+rX-.');
        Cell('US', 'S', 'T', false, 'ipH!Report 95011 is a processing-only report. Output cannot be rip!Report 95011 is a processing-only report. Output cannot be r');
        Cell('US', 'S', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+!Report 95011 is a processing-only report. Output cannot be r+');
        Cell('Uq', 'S', 'T', false, 'ipH!Report 95011 is a processing-only report. Output cannot be ripH!B');
        Cell('Uq', 'S', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+H+q+.');
        Cell('Uo', 'X', 'T', false, 'ipHrXU!R');
        Cell('Uo', 'X', '', true, 'ipH+rX-U-!Rip+');
        Cell('UU', 'X', 'T', false, 'ipHrXU!R');
        Cell('UU', 'X', '', true, 'ipH+rX-U-!Rip+');
        Cell('UX', 'X', 'T', false, 'ipHrXU!R');
        Cell('UX', 'X', '', true, 'ipH+rX-U-!R-');
        Cell('US', 'X', 'T', false, 'ipHrXU!Report 95011 is a processing-only report. Output cannot be r');
        Cell('US', 'X', '', true, 'ipH+rX-U-!Report 95011 is a processing-only report. Output cannot be r-');
        Cell('Uq', 'X', 'T', false, 'ipHrXUH!B');
        Cell('Uq', 'X', '', true, 'ipH+rX-U-H+q+.');
        Cell('Uo', 'W', 'T', false, 'ipHrWU!R');
        Cell('Uo', 'W', '', true, 'ipH+rW-U-!Rip+');
        Cell('UU', 'W', 'T', false, 'ipHrWU!R');
        Cell('UU', 'W', '', true, 'ipH+rW-U-!Rip+');
        Cell('UX', 'W', 'T', false, 'ipHrWU!R');
        Cell('UX', 'W', '', true, 'ipH+rW-U-!R-');
        Cell('US', 'W', 'T', false, 'ipHrWU!Report 95011 is a processing-only report. Output cannot be r');
        Cell('US', 'W', '', true, 'ipH+rW-U-!Report 95011 is a processing-only report. Output cannot be r-');
        Cell('Uq', 'W', 'T', false, 'ipHrWUH!B');
        Cell('Uq', 'W', '', true, 'ipH+rW-U-H+q+.');
        Cell('Uo', 'U', 'T', false, 'ipHHUUH!B');
        Cell('Uo', 'U', '', true, 'ipH+H+U+U+H+oip+.');
        Cell('UU', 'U', 'T', false, 'ipHHUUH!B');
        Cell('UU', 'U', '', true, 'ipH+H+U+U+H+U+.');
        Cell('UX', 'U', 'T', false, 'ipHHUUrX.');
        Cell('UX', 'U', '', true, 'ipH+H+U+U+rX-.');
        Cell('US', 'U', 'T', false, 'ipHHUU!Report 95011 is a processing-only report. Output cannot be r');
        Cell('US', 'U', '', true, 'ipH+H+U+U+!Report 95011 is a processing-only report. Output cannot be r+');
        Cell('Uq', 'U', 'T', false, 'ipHHUUH!B');
        Cell('Uq', 'U', '', true, 'ipH+H+U+U+H+q+.');
        Cell('Uo', 'o', 'T', false, 'ipHHoUH!B');
        Cell('Uo', 'o', '', true, 'ipH+H+oip+U+H+oip+.');
        Cell('UU', 'o', 'T', false, 'ipHHoUH!B');
        Cell('UU', 'o', '', true, 'ipH+H+oip+U+H+U+.');
        Cell('UX', 'o', 'T', false, 'ipHHoUrX.');
        Cell('UX', 'o', '', true, 'ipH+H+oip+U+rX-.');
        Cell('US', 'o', 'T', false, 'ipHHoU!Report 95011 is a processing-only report. Output cannot be r');
        Cell('US', 'o', '', true, 'ipH+H+oip+U+!Report 95011 is a processing-only report. Output cannot be r+');
        Cell('Uq', 'o', 'T', false, 'ipHHoUH!B');
        Cell('Uq', 'o', '', true, 'ipH+H+oip+U+H+q+.');
        Cell('Uo', 'q', 'T', false, 'ipHHqUH!B');
        Cell('Uo', 'q', '', true, 'ipH+H+q+U+H+oip+.');
        Cell('UU', 'q', 'T', false, 'ipHHqUH!B');
        Cell('UU', 'q', '', true, 'ipH+H+q+U+H+U+.');
        Cell('UX', 'q', 'T', false, 'ipHHqUrX.');
        Cell('UX', 'q', '', true, 'ipH+H+q+U+rX-.');
        Cell('US', 'q', 'T', false, 'ipHHqU!Report 95011 is a processing-only report. Output cannot be r');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Back_2()
    begin
        Cell('Uo', 'C', 'T', false, 'ipHCUH!B');
        Cell('Uo', 'C', '', true, 'ipH+Cip+U+H+oip+.');
        Cell('UU', 'C', 'T', false, 'ipHCUH!B');
        Cell('UU', 'C', '', true, 'ipH+Cip+U+H+U+.');
        Cell('UX', 'C', 'T', false, 'ipHCUrX.');
        Cell('UX', 'C', '', true, 'ipH+Cip+U+rX-.');
        Cell('US', 'C', 'T', false, 'ipHCU!Report 95011 is a processing-only report. Output cannot be r');
        Cell('US', 'C', '', true, 'ipH+Cip+U+!Report 95011 is a processing-only report. Output cannot be r+');
        Cell('Uq', 'C', 'T', false, 'ipHCUH!B');
        Cell('Uq', 'C', '', true, 'ipH+Cip+U+H+q+.');
        Cell('Uo', '1', 'T', false, 'ipH1UH!B');
        Cell('Uo', '1', '', true, 'ipH+1+U+H+oip+.');
        Cell('UU', '1', 'T', false, 'ipH1UH!B');
        Cell('UU', '1', '', true, 'ipH+1+U+H+U+.');
        Cell('UX', '1', 'T', false, 'ipH1UrX.');
        Cell('UX', '1', '', true, 'ipH+1+U+rX-.');
        Cell('US', '1', 'T', false, 'ipH1U!Report 95011 is a processing-only report. Output cannot be r');
        Cell('US', '1', '', true, 'ipH+1+U+!Report 95011 is a processing-only report. Output cannot be r+');
        Cell('Uq', '1', 'T', false, 'ipH1UH!B');
        Cell('Uq', '1', '', true, 'ipH+1+U+H+q+.');
        Cell('Uo', '0', 'T', false, 'ipH0Uro.');
        Cell('Uo', '0', '', true, 'ipH+0-U-roip+.');
        Cell('UU', '0', 'T', false, 'ipH0UrU.');
        Cell('UU', '0', '', true, 'ipH+0-U-rU-.');
        Cell('UX', '0', 'T', false, 'ipH0UrX.');
        Cell('UX', '0', '', true, 'ipH+0-U-rX-.');
        Cell('US', '0', 'T', false, 'ipH0U!Report 95011 is a processing-only report. Output cannot be r');
        Cell('US', '0', '', true, 'ipH+0-U-!Report 95011 is a processing-only report. Output cannot be r-');
        Cell('Uq', '0', 'T', false, 'ipH0UH!B');
        Cell('Uq', '0', '', true, 'ipH+0-U-H+q+.');
        Cell('oo', 'S', 'T', false, 'ipH!Report 95011 is a processing-only report. Output cannot be ripH!B');
        Cell('oo', 'S', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+H+oip+.');
        Cell('oU', 'S', 'T', false, 'ipH!Report 95011 is a processing-only report. Output cannot be ripH!B');
        Cell('oU', 'S', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+H+U+.');
        Cell('oX', 'S', 'T', false, 'ipH!Report 95011 is a processing-only report. Output cannot be riprX.');
        Cell('oX', 'S', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+rX-.');
        Cell('oS', 'S', 'T', false, 'ipH!Report 95011 is a processing-only report. Output cannot be rip!Report 95011 is a processing-only report. Output cannot be r');
        Cell('oS', 'S', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+!Report 95011 is a processing-only report. Output cannot be r+');
        Cell('oq', 'S', 'T', false, 'ipH!Report 95011 is a processing-only report. Output cannot be ripH!B');
        Cell('oq', 'S', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+H+q+.');
        Cell('oo', 'X', 'T', false, 'ipHrXoipH!B');
        Cell('oo', 'X', '', true, 'ipH+rX-oip+H+oip+.');
        Cell('oU', 'X', 'T', false, 'ipHrXoipH!B');
        Cell('oU', 'X', '', true, 'ipH+rX-oip+H+U+.');
        Cell('oX', 'X', 'T', false, 'ipHrXoiprX.');
        Cell('oX', 'X', '', true, 'ipH+rX-oip+rX-.');
        Cell('oS', 'X', 'T', false, 'ipHrXoip!Report 95011 is a processing-only report. Output cannot be r');
        Cell('oS', 'X', '', true, 'ipH+rX-oip+!Report 95011 is a processing-only report. Output cannot be r+');
        Cell('oq', 'X', 'T', false, 'ipHrXoipH!B');
        Cell('oq', 'X', '', true, 'ipH+rX-oip+H+q+.');
        Cell('oo', 'W', 'T', false, 'ipHrWoipH!B');
        Cell('oo', 'W', '', true, 'ipH+rW-oip+H+oip+.');
        Cell('oU', 'W', 'T', false, 'ipHrWoipH!B');
        Cell('oU', 'W', '', true, 'ipH+rW-oip+H+U+.');
        Cell('oX', 'W', 'T', false, 'ipHrWoiprX.');
        Cell('oX', 'W', '', true, 'ipH+rW-oip+rX-.');
        Cell('oS', 'W', 'T', false, 'ipHrWoip!Report 95011 is a processing-only report. Output cannot be r');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Back_3()
    begin
        Cell('oo', 'U', 'T', false, 'ipHHUoipH!B');
        Cell('oo', 'U', '', true, 'ipH+H+U+oip+H+oip+.');
        Cell('oU', 'U', 'T', false, 'ipHHUoipH!B');
        Cell('oU', 'U', '', true, 'ipH+H+U+oip+H+U+.');
        Cell('oX', 'U', 'T', false, 'ipHHUoiprX.');
        Cell('oX', 'U', '', true, 'ipH+H+U+oip+rX-.');
        Cell('oS', 'U', 'T', false, 'ipHHUoip!Report 95011 is a processing-only report. Output cannot be r');
        Cell('oS', 'U', '', true, 'ipH+H+U+oip+!Report 95011 is a processing-only report. Output cannot be r+');
        Cell('oq', 'U', 'T', false, 'ipHHUoipH!B');
        Cell('oq', 'U', '', true, 'ipH+H+U+oip+H+q+.');
        Cell('oo', 'o', 'T', false, 'ipHHooipH!B');
        Cell('oo', 'o', '', true, 'ipH+H+oip+oip+H+oip+.');
        Cell('oU', 'o', 'T', false, 'ipHHooipH!B');
        Cell('oU', 'o', '', true, 'ipH+H+oip+oip+H+U+.');
        Cell('oX', 'o', 'T', false, 'ipHHooiprX.');
        Cell('oX', 'o', '', true, 'ipH+H+oip+oip+rX-.');
        Cell('oS', 'o', 'T', false, 'ipHHooip!Report 95011 is a processing-only report. Output cannot be r');
        Cell('oS', 'o', '', true, 'ipH+H+oip+oip+!Report 95011 is a processing-only report. Output cannot be r+');
        Cell('oq', 'o', 'T', false, 'ipHHooipH!B');
        Cell('oq', 'o', '', true, 'ipH+H+oip+oip+H+q+.');
        Cell('oo', 'q', 'T', false, 'ipHHqoipH!B');
        Cell('oo', 'q', '', true, 'ipH+H+q+oip+H+oip+.');
        Cell('oU', 'q', 'T', false, 'ipHHqoipH!B');
        Cell('oU', 'q', '', true, 'ipH+H+q+oip+H+U+.');
        Cell('oX', 'q', 'T', false, 'ipHHqoiprX.');
        Cell('oX', 'q', '', true, 'ipH+H+q+oip+rX-.');
        Cell('oS', 'q', 'T', false, 'ipHHqoip!Report 95011 is a processing-only report. Output cannot be r');
        Cell('oS', 'q', '', true, 'ipH+H+q+oip+!Report 95011 is a processing-only report. Output cannot be r+');
        Cell('oq', 'q', 'T', false, 'ipHHqoipH!B');
        Cell('oq', 'q', '', true, 'ipH+H+q+oip+H+q+.');
        Cell('oo', 'C', 'T', false, 'ipHCoipH!B');
        Cell('oo', 'C', '', true, 'ipH+Cip+oip+H+oip+.');
        Cell('oU', 'C', 'T', false, 'ipHCoipH!B');
        Cell('oU', 'C', '', true, 'ipH+Cip+oip+H+U+.');
        Cell('oX', 'C', 'T', false, 'ipHCoiprX.');
        Cell('oX', 'C', '', true, 'ipH+Cip+oip+rX-.');
        Cell('oS', 'C', 'T', false, 'ipHCoip!Report 95011 is a processing-only report. Output cannot be r');
        Cell('oS', 'C', '', true, 'ipH+Cip+oip+!Report 95011 is a processing-only report. Output cannot be r+');
        Cell('oq', 'C', 'T', false, 'ipHCoipH!B');
        Cell('oq', 'C', '', true, 'ipH+Cip+oip+H+q+.');
        Cell('oo', '1', 'T', false, 'ipH1oipH!B');
        Cell('oo', '1', '', true, 'ipH+1+oip+H+oip+.');
        Cell('oU', '1', 'T', false, 'ipH1oipH!B');
        Cell('oU', '1', '', true, 'ipH+1+oip+H+U+.');
        Cell('oX', '1', 'T', false, 'ipH1oiprX.');
        Cell('oX', '1', '', true, 'ipH+1+oip+rX-.');
        Cell('oS', '1', 'T', false, 'ipH1oip!Report 95011 is a processing-only report. Output cannot be r');
        Cell('oS', '1', '', true, 'ipH+1+oip+!Report 95011 is a processing-only report. Output cannot be r+');
        Cell('oq', '1', 'T', false, 'ipH1oipH!B');
        Cell('oq', '1', '', true, 'ipH+1+oip+H+q+.');
        Cell('oo', '0', 'T', false, 'ipH0oipH!B');
        Cell('oo', '0', '', true, 'ipH+0-oip+H+oip+.');
        Cell('oU', '0', 'T', false, 'ipH0oipH!B');
        Cell('oU', '0', '', true, 'ipH+0-oip+H+U+.');
        Cell('oX', '0', 'T', false, 'ipH0oiprX.');
        Cell('oX', '0', '', true, 'ipH+0-oip+rX-.');
        Cell('oS', '0', 'T', false, 'ipH0oip!Report 95011 is a processing-only report. Output cannot be r');
        Cell('oS', '0', '', true, 'ipH+0-oip+!Report 95011 is a processing-only report. Output cannot be r+');
        Cell('oq', '0', 'T', false, 'ipH0oipH!B');
        Cell('oq', '0', '', true, 'ipH+0-oip+H+q+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Back_4()
    begin
        Cell('qo', 'S', 'T', false, 'ipH!Report 95011 is a processing-only report. Output cannot be rH!B');
        Cell('qo', 'S', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be r+H+oip+.');
        Cell('qU', 'S', 'T', false, 'ipH!Report 95011 is a processing-only report. Output cannot be rH!B');
        Cell('qU', 'S', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be r+H+U+.');
        Cell('qX', 'S', 'T', false, 'ipH!Report 95011 is a processing-only report. Output cannot be rrX.');
        Cell('qX', 'S', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be r+rX-.');
        Cell('qS', 'S', 'T', false, 'ipH!Report 95011 is a processing-only report. Output cannot be r!Report 95011 is a processing-only report. Output cannot be r');
        Cell('qS', 'S', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be r+!Report 95011 is a processing-only report. Output cannot be r+');
        Cell('qq', 'S', 'T', false, 'ipH!Report 95011 is a processing-only report. Output cannot be rH!B');
        Cell('qq', 'S', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be r+H+q+.');
        Cell('qo', 'X', 'T', false, 'ipHrXq!R');
        Cell('qo', 'X', '', true, 'ipH+rX-q-!Rip+');
        Cell('qU', 'X', 'T', false, 'ipHrXq!R');
        Cell('qU', 'X', '', true, 'ipH+rX-q-!Rip+');
        Cell('qX', 'X', 'T', false, 'ipHrXq!R');
        Cell('qX', 'X', '', true, 'ipH+rX-q-!R-');
        Cell('qS', 'X', 'T', false, 'ipHrXq!Report 95011 is a processing-only report. Output cannot be r');
        Cell('qS', 'X', '', true, 'ipH+rX-q-!Report 95011 is a processing-only report. Output cannot be r-');
        Cell('qq', 'X', 'T', false, 'ipHrXqH!B');
        Cell('qq', 'X', '', true, 'ipH+rX-q-H+q+.');
        Cell('qo', 'W', 'T', false, 'ipHrWq!R');
        Cell('qo', 'W', '', true, 'ipH+rW-q-!Rip+');
        Cell('qU', 'W', 'T', false, 'ipHrWq!R');
        Cell('qU', 'W', '', true, 'ipH+rW-q-!Rip+');
        Cell('qX', 'W', 'T', false, 'ipHrWq!R');
        Cell('qX', 'W', '', true, 'ipH+rW-q-!R-');
        Cell('qS', 'W', 'T', false, 'ipHrWq!Report 95011 is a processing-only report. Output cannot be r');
        Cell('qS', 'W', '', true, 'ipH+rW-q-!Report 95011 is a processing-only report. Output cannot be r-');
        Cell('qq', 'W', 'T', false, 'ipHrWqH!B');
        Cell('qq', 'W', '', true, 'ipH+rW-q-H+q+.');
        Cell('qo', 'U', 'T', false, 'ipHHUqH!B');
        Cell('qo', 'U', '', true, 'ipH+H+U+q+H+oip+.');
        Cell('qU', 'U', 'T', false, 'ipHHUqH!B');
        Cell('qU', 'U', '', true, 'ipH+H+U+q+H+U+.');
        Cell('qX', 'U', 'T', false, 'ipHHUqrX.');
        Cell('qX', 'U', '', true, 'ipH+H+U+q+rX-.');
        Cell('qS', 'U', 'T', false, 'ipHHUq!Report 95011 is a processing-only report. Output cannot be r');
        Cell('qS', 'U', '', true, 'ipH+H+U+q+!Report 95011 is a processing-only report. Output cannot be r+');
        Cell('qq', 'U', 'T', false, 'ipHHUqH!B');
        Cell('qq', 'U', '', true, 'ipH+H+U+q+H+q+.');
        Cell('qo', 'o', 'T', false, 'ipHHoqH!B');
        Cell('qo', 'o', '', true, 'ipH+H+oip+q+H+oip+.');
        Cell('qU', 'o', 'T', false, 'ipHHoqH!B');
        Cell('qU', 'o', '', true, 'ipH+H+oip+q+H+U+.');
        Cell('qX', 'o', 'T', false, 'ipHHoqrX.');
        Cell('qX', 'o', '', true, 'ipH+H+oip+q+rX-.');
        Cell('qS', 'o', 'T', false, 'ipHHoq!Report 95011 is a processing-only report. Output cannot be r');
        Cell('qS', 'o', '', true, 'ipH+H+oip+q+!Report 95011 is a processing-only report. Output cannot be r+');
        Cell('qq', 'o', 'T', false, 'ipHHoqH!B');
        Cell('qq', 'o', '', true, 'ipH+H+oip+q+H+q+.');
        Cell('qo', 'q', 'T', false, 'ipHHqqH!B');
        Cell('qo', 'q', '', true, 'ipH+H+q+q+H+oip+.');
        Cell('qU', 'q', 'T', false, 'ipHHqqH!B');
        Cell('qU', 'q', '', true, 'ipH+H+q+q+H+U+.');
        Cell('qX', 'q', 'T', false, 'ipHHqqrX.');
        Cell('qX', 'q', '', true, 'ipH+H+q+q+rX-.');
        Cell('qS', 'q', 'T', false, 'ipHHqq!Report 95011 is a processing-only report. Output cannot be r');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Back_5()
    begin
        Cell('qo', 'C', 'T', false, 'ipHCqH!B');
        Cell('qo', 'C', '', true, 'ipH+Cip+q+H+oip+.');
        Cell('qU', 'C', 'T', false, 'ipHCqH!B');
        Cell('qU', 'C', '', true, 'ipH+Cip+q+H+U+.');
        Cell('qX', 'C', 'T', false, 'ipHCqrX.');
        Cell('qX', 'C', '', true, 'ipH+Cip+q+rX-.');
        Cell('qS', 'C', 'T', false, 'ipHCq!Report 95011 is a processing-only report. Output cannot be r');
        Cell('qS', 'C', '', true, 'ipH+Cip+q+!Report 95011 is a processing-only report. Output cannot be r+');
        Cell('qq', 'C', 'T', false, 'ipHCqH!B');
        Cell('qq', 'C', '', true, 'ipH+Cip+q+H+q+.');
        Cell('qo', '1', 'T', false, 'ipH1qH!B');
        Cell('qo', '1', '', true, 'ipH+1+q+H+oip+.');
        Cell('qU', '1', 'T', false, 'ipH1qH!B');
        Cell('qU', '1', '', true, 'ipH+1+q+H+U+.');
        Cell('qX', '1', 'T', false, 'ipH1qrX.');
        Cell('qX', '1', '', true, 'ipH+1+q+rX-.');
        Cell('qS', '1', 'T', false, 'ipH1q!Report 95011 is a processing-only report. Output cannot be r');
        Cell('qS', '1', '', true, 'ipH+1+q+!Report 95011 is a processing-only report. Output cannot be r+');
        Cell('qq', '1', 'T', false, 'ipH1qH!B');
        Cell('qq', '1', '', true, 'ipH+1+q+H+q+.');
        Cell('qo', '0', 'T', false, 'ipH0qro.');
        Cell('qo', '0', '', true, 'ipH+0-q-roip+.');
        Cell('qU', '0', 'T', false, 'ipH0qrU.');
        Cell('qU', '0', '', true, 'ipH+0-q-rU-.');
        Cell('qX', '0', 'T', false, 'ipH0qrX.');
        Cell('qX', '0', '', true, 'ipH+0-q-rX-.');
        Cell('qS', '0', 'T', false, 'ipH0q!Report 95011 is a processing-only report. Output cannot be r');
        Cell('qS', '0', '', true, 'ipH+0-q-!Report 95011 is a processing-only report. Output cannot be r-');
        Cell('qq', '0', 'T', false, 'ipH0qH!B');
        Cell('qq', '0', '', true, 'ipH+0-q-H+q+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Test3_1()
    begin
        Cell('1Xo', '', '', true, 'ip1+rX-!Rip+');
        Cell('1Xo', '', 'T', false, 'ip1rX!R');
        Cell('1XU', '', '', true, 'ip1+rX-!Rip+');
        Cell('1XU', '', 'T', false, 'ip1rX!R');
        Cell('1XX', '', '', true, 'ip1+rX-!R-');
        Cell('1XW', '', '', true, 'ip1+rX-!R-');
        Cell('1XS', '', '', true, 'ip1+rX-!Report 95011 is a processing-only report. Output cannot be r-');
        Cell('1Xq', '', '', true, 'ip1+rX-H+q+.');
        Cell('1Wo', '', '', true, 'ip1+rW-!Rip+');
        Cell('1Wo', '', 'T', false, 'ip1rW!R');
        Cell('1WU', '', '', true, 'ip1+rW-!Rip+');
        Cell('1WU', '', 'T', false, 'ip1rW!R');
        Cell('1WX', '', '', true, 'ip1+rW-!R-');
        Cell('1WW', '', '', true, 'ip1+rW-!R-');
        Cell('1WS', '', '', true, 'ip1+rW-!Report 95011 is a processing-only report. Output cannot be r-');
        Cell('1Wq', '', '', true, 'ip1+rW-H+q+.');
        Cell('1So', '', '', true, 'ip1+!Report 95011 is a processing-only report. Output cannot be r+H+oip+.');
        Cell('1So', '', 'T', false, 'ip1!Report 95011 is a processing-only report. Output cannot be rH!B');
        Cell('1SU', '', '', true, 'ip1+!Report 95011 is a processing-only report. Output cannot be r+H+U+.');
        Cell('1SU', '', 'T', false, 'ip1!Report 95011 is a processing-only report. Output cannot be rH!B');
        Cell('1SX', '', '', true, 'ip1+!Report 95011 is a processing-only report. Output cannot be r+rX-.');
        Cell('1SW', '', '', true, 'ip1+!Report 95011 is a processing-only report. Output cannot be r+rW-.');
        Cell('1SS', '', '', true, 'ip1+!Report 95011 is a processing-only report. Output cannot be r+!Report 95011 is a processing-only report. Output cannot be r+');
        Cell('1Sq', '', '', true, 'ip1+!Report 95011 is a processing-only report. Output cannot be r+H+q+.');
        Cell('1qo', '', '', true, 'ip1+H+q+H+oip+.');
        Cell('1qo', '', 'T', false, 'ip1HqH!B');
        Cell('1qU', '', '', true, 'ip1+H+q+H+U+.');
        Cell('1qU', '', 'T', false, 'ip1HqH!B');
        Cell('1qX', '', '', true, 'ip1+H+q+rX-.');
        Cell('1qW', '', '', true, 'ip1+H+q+rW-.');
        Cell('1qS', '', '', true, 'ip1+H+q+!Report 95011 is a processing-only report. Output cannot be r+');
        Cell('1qq', '', '', true, 'ip1+H+q+H+q+.');
        Cell('1oo', '', '', true, 'ip1+H+oip+H+oip+.');
        Cell('1oo', '', 'T', false, 'ip1HoipH!B');
        Cell('1oU', '', '', true, 'ip1+H+oip+H+U+.');
        Cell('1oU', '', 'T', false, 'ip1HoipH!B');
        Cell('1oX', '', '', true, 'ip1+H+oip+rX-.');
        Cell('1oW', '', '', true, 'ip1+H+oip+rW-.');
        Cell('1oS', '', '', true, 'ip1+H+oip+!Report 95011 is a processing-only report. Output cannot be r+');
        Cell('1oq', '', '', true, 'ip1+H+oip+H+q+.');
        Cell('1Uo', '', '', true, 'ip1+H+U+H+oip+.');
        Cell('1Uo', '', 'T', false, 'ip1HUH!B');
        Cell('1UU', '', '', true, 'ip1+H+U+H+U+.');
        Cell('1UU', '', 'T', false, 'ip1HUH!B');
        Cell('1UX', '', '', true, 'ip1+H+U+rX-.');
        Cell('1UW', '', '', true, 'ip1+H+U+rW-.');
        Cell('1US', '', '', true, 'ip1+H+U+!Report 95011 is a processing-only report. Output cannot be r+');
        Cell('1Uq', '', '', true, 'ip1+H+U+H+q+.');
        Cell('0Xo', '', '', true, 'ip0-rX-!Rip+');
        Cell('0Xo', '', 'T', false, 'ip0rX!R');
        Cell('0XU', '', '', true, 'ip0-rX-!Rip+');
        Cell('0XU', '', 'T', false, 'ip0rX!R');
        Cell('0XX', '', '', true, 'ip0-rX-!R-');
        Cell('0XW', '', '', true, 'ip0-rX-!R-');
        Cell('0XS', '', '', true, 'ip0-rX-!Report 95011 is a processing-only report. Output cannot be r-');
        Cell('0Xq', '', '', true, 'ip0-rX-H+q+.');
        Cell('0Wo', '', '', true, 'ip0-rW-!Rip+');
        Cell('0Wo', '', 'T', false, 'ip0rW!R');
        Cell('0WU', '', '', true, 'ip0-rW-!Rip+');
        Cell('0WU', '', 'T', false, 'ip0rW!R');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Test3_2()
    begin
        Cell('0WX', '', '', true, 'ip0-rW-!R-');
        Cell('0WW', '', '', true, 'ip0-rW-!R-');
        Cell('0WS', '', '', true, 'ip0-rW-!Report 95011 is a processing-only report. Output cannot be r-');
        Cell('0Wq', '', '', true, 'ip0-rW-H+q+.');
        Cell('0So', '', '', true, 'ip0-!Report 95011 is a processing-only report. Output cannot be r-roip+.');
        Cell('0So', '', 'T', false, 'ip0!Report 95011 is a processing-only report. Output cannot be rro.');
        Cell('0SU', '', '', true, 'ip0-!Report 95011 is a processing-only report. Output cannot be r-rU-.');
        Cell('0SU', '', 'T', false, 'ip0!Report 95011 is a processing-only report. Output cannot be rrU.');
        Cell('0SX', '', '', true, 'ip0-!Report 95011 is a processing-only report. Output cannot be r-rX-.');
        Cell('0SW', '', '', true, 'ip0-!Report 95011 is a processing-only report. Output cannot be r-rW-.');
        Cell('0SS', '', '', true, 'ip0-!Report 95011 is a processing-only report. Output cannot be r-!Report 95011 is a processing-only report. Output cannot be r-');
        Cell('0Sq', '', '', true, 'ip0-!Report 95011 is a processing-only report. Output cannot be r-H+q+.');
        Cell('0qo', '', '', true, 'ip0-H+q+H+oip+.');
        Cell('0qo', '', 'T', false, 'ip0HqH!B');
        Cell('0qU', '', '', true, 'ip0-H+q+H+U+.');
        Cell('0qU', '', 'T', false, 'ip0HqH!B');
        Cell('0qX', '', '', true, 'ip0-H+q+rX-.');
        Cell('0qW', '', '', true, 'ip0-H+q+rW-.');
        Cell('0qS', '', '', true, 'ip0-H+q+!Report 95011 is a processing-only report. Output cannot be r+');
        Cell('0qq', '', '', true, 'ip0-H+q+H+q+.');
        Cell('0oo', '', '', true, 'ip0-roip+H+oip+.');
        Cell('0oo', '', 'T', false, 'ip0roipH!B');
        Cell('0oU', '', '', true, 'ip0-roip+H+U+.');
        Cell('0oU', '', 'T', false, 'ip0roipH!B');
        Cell('0oX', '', '', true, 'ip0-roip+rX-.');
        Cell('0oW', '', '', true, 'ip0-roip+rW-.');
        Cell('0oS', '', '', true, 'ip0-roip+!Report 95011 is a processing-only report. Output cannot be r+');
        Cell('0oq', '', '', true, 'ip0-roip+H+q+.');
        Cell('0Uo', '', '', true, 'ip0-rU-!Rip+');
        Cell('0Uo', '', 'T', false, 'ip0rU!R');
        Cell('0UU', '', '', true, 'ip0-rU-!Rip+');
        Cell('0UU', '', 'T', false, 'ip0rU!R');
        Cell('0UX', '', '', true, 'ip0-rU-!R-');
        Cell('0UW', '', '', true, 'ip0-rU-!R-');
        Cell('0US', '', '', true, 'ip0-rU-!Report 95011 is a processing-only report. Output cannot be r-');
        Cell('0Uq', '', '', true, 'ip0-rU-H+q+.');
        Cell('XXo', '', '', true, 'iprX-!R-!Rip+');
        Cell('XXo', '', 'T', false, 'iprX!R!R');
        Cell('XXU', '', '', true, 'iprX-!R-!Rip+');
        Cell('XXU', '', 'T', false, 'iprX!R!R');
        Cell('XXX', '', '', true, 'iprX-!R-!R-');
        Cell('XXW', '', '', true, 'iprX-!R-!R-');
        Cell('XXS', '', '', true, 'iprX-!R-!Report 95011 is a processing-only report. Output cannot be r-');
        Cell('XXq', '', '', true, 'iprX-!R-H+q+.');
        Cell('XWo', '', '', true, 'iprX-!R-!Rip+');
        Cell('XWo', '', 'T', false, 'iprX!R!R');
        Cell('XWU', '', '', true, 'iprX-!R-!Rip+');
        Cell('XWU', '', 'T', false, 'iprX!R!R');
        Cell('XWX', '', '', true, 'iprX-!R-!R-');
        Cell('XWW', '', '', true, 'iprX-!R-!R-');
        Cell('XWS', '', '', true, 'iprX-!R-!Report 95011 is a processing-only report. Output cannot be r-');
        Cell('XWq', '', '', true, 'iprX-!R-H+q+.');
        Cell('XSo', '', '', true, 'iprX-!Report 95011 is a processing-only report. Output cannot be r-!Rip+');
        Cell('XSo', '', 'T', false, 'iprX!Report 95011 is a processing-only report. Output cannot be r!R');
        Cell('XSU', '', '', true, 'iprX-!Report 95011 is a processing-only report. Output cannot be r-!Rip+');
        Cell('XSU', '', 'T', false, 'iprX!Report 95011 is a processing-only report. Output cannot be r!R');
        Cell('XSX', '', '', true, 'iprX-!Report 95011 is a processing-only report. Output cannot be r-!R-');
        Cell('XSW', '', '', true, 'iprX-!Report 95011 is a processing-only report. Output cannot be r-!R-');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Test3_3()
    begin
        Cell('Xqo', '', '', true, 'iprX-H+q+H+oip+.');
        Cell('Xqo', '', 'T', false, 'iprXHqH!B');
        Cell('XqU', '', '', true, 'iprX-H+q+H+U+.');
        Cell('XqU', '', 'T', false, 'iprXHqH!B');
        Cell('XqX', '', '', true, 'iprX-H+q+!R-');
        Cell('XqW', '', '', true, 'iprX-H+q+!R-');
        Cell('XqS', '', '', true, 'iprX-H+q+!Report 95011 is a processing-only report. Output cannot be r+');
        Cell('Xqq', '', '', true, 'iprX-H+q+H+q+.');
        Cell('Xoo', '', '', true, 'iprX-!Rip+H+oip+.');
        Cell('Xoo', '', 'T', false, 'iprX!RipH!B');
        Cell('XoU', '', '', true, 'iprX-!Rip+H+U+.');
        Cell('XoU', '', 'T', false, 'iprX!RipH!B');
        Cell('XoX', '', '', true, 'iprX-!Rip+rX-.');
        Cell('XoW', '', '', true, 'iprX-!Rip+rW-.');
        Cell('XoS', '', '', true, 'iprX-!Rip+!Report 95011 is a processing-only report. Output cannot be r+');
        Cell('Xoq', '', '', true, 'iprX-!Rip+H+q+.');
        Cell('XUo', '', '', true, 'iprX-!Rip+H+oip+.');
        Cell('XUo', '', 'T', false, 'iprX!RipH!B');
        Cell('XUU', '', '', true, 'iprX-!Rip+H+U+.');
        Cell('XUU', '', 'T', false, 'iprX!RipH!B');
        Cell('XUX', '', '', true, 'iprX-!Rip+rX-.');
        Cell('XUW', '', '', true, 'iprX-!Rip+rW-.');
        Cell('XUS', '', '', true, 'iprX-!Rip+!Report 95011 is a processing-only report. Output cannot be r+');
        Cell('XUq', '', '', true, 'iprX-!Rip+H+q+.');
        Cell('WXo', '', '', true, 'iprW-!R-!Rip+');
        Cell('WXo', '', 'T', false, 'iprW!R!R');
        Cell('WXU', '', '', true, 'iprW-!R-!Rip+');
        Cell('WXU', '', 'T', false, 'iprW!R!R');
        Cell('WXX', '', '', true, 'iprW-!R-!R-');
        Cell('WXW', '', '', true, 'iprW-!R-!R-');
        Cell('WXS', '', '', true, 'iprW-!R-!Report 95011 is a processing-only report. Output cannot be r-');
        Cell('WXq', '', '', true, 'iprW-!R-H+q+.');
        Cell('WWo', '', '', true, 'iprW-!R-!Rip+');
        Cell('WWo', '', 'T', false, 'iprW!R!R');
        Cell('WWU', '', '', true, 'iprW-!R-!Rip+');
        Cell('WWU', '', 'T', false, 'iprW!R!R');
        Cell('WWX', '', '', true, 'iprW-!R-!R-');
        Cell('WWW', '', '', true, 'iprW-!R-!R-');
        Cell('WWS', '', '', true, 'iprW-!R-!Report 95011 is a processing-only report. Output cannot be r-');
        Cell('WWq', '', '', true, 'iprW-!R-H+q+.');
        Cell('WSo', '', '', true, 'iprW-!Report 95011 is a processing-only report. Output cannot be r-!Rip+');
        Cell('WSo', '', 'T', false, 'iprW!Report 95011 is a processing-only report. Output cannot be r!R');
        Cell('WSU', '', '', true, 'iprW-!Report 95011 is a processing-only report. Output cannot be r-!Rip+');
        Cell('WSU', '', 'T', false, 'iprW!Report 95011 is a processing-only report. Output cannot be r!R');
        Cell('WSX', '', '', true, 'iprW-!Report 95011 is a processing-only report. Output cannot be r-!R-');
        Cell('WSW', '', '', true, 'iprW-!Report 95011 is a processing-only report. Output cannot be r-!R-');
        Cell('WSS', '', '', true, 'iprW-!Report 95011 is a processing-only report. Output cannot be r-!Report 95011 is a processing-only report. Output cannot be r-');
        Cell('WSq', '', '', true, 'iprW-!Report 95011 is a processing-only report. Output cannot be r-H+q+.');
        Cell('Wqo', '', '', true, 'iprW-H+q+H+oip+.');
        Cell('Wqo', '', 'T', false, 'iprWHqH!B');
        Cell('WqU', '', '', true, 'iprW-H+q+H+U+.');
        Cell('WqU', '', 'T', false, 'iprWHqH!B');
        Cell('WqX', '', '', true, 'iprW-H+q+!R-');
        Cell('WqW', '', '', true, 'iprW-H+q+!R-');
        Cell('WqS', '', '', true, 'iprW-H+q+!Report 95011 is a processing-only report. Output cannot be r+');
        Cell('Wqq', '', '', true, 'iprW-H+q+H+q+.');
        Cell('Woo', '', '', true, 'iprW-!Rip+H+oip+.');
        Cell('Woo', '', 'T', false, 'iprW!RipH!B');
        Cell('WoU', '', '', true, 'iprW-!Rip+H+U+.');
        Cell('WoU', '', 'T', false, 'iprW!RipH!B');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Test3_4()
    begin
        Cell('WoX', '', '', true, 'iprW-!Rip+rX-.');
        Cell('WoW', '', '', true, 'iprW-!Rip+rW-.');
        Cell('WoS', '', '', true, 'iprW-!Rip+!Report 95011 is a processing-only report. Output cannot be r+');
        Cell('Woq', '', '', true, 'iprW-!Rip+H+q+.');
        Cell('WUo', '', '', true, 'iprW-!Rip+H+oip+.');
        Cell('WUo', '', 'T', false, 'iprW!RipH!B');
        Cell('WUU', '', '', true, 'iprW-!Rip+H+U+.');
        Cell('WUU', '', 'T', false, 'iprW!RipH!B');
        Cell('WUX', '', '', true, 'iprW-!Rip+rX-.');
        Cell('WUW', '', '', true, 'iprW-!Rip+rW-.');
        Cell('WUS', '', '', true, 'iprW-!Rip+!Report 95011 is a processing-only report. Output cannot be r+');
        Cell('WUq', '', '', true, 'iprW-!Rip+H+q+.');
        Cell('SXo', '', '', true, 'ip!Report 95011 is a processing-only report. Output cannot be r+rX-!Rip+');
        Cell('SXo', '', 'T', false, 'ip!Report 95011 is a processing-only report. Output cannot be rrX!R');
        Cell('SXU', '', '', true, 'ip!Report 95011 is a processing-only report. Output cannot be r+rX-!Rip+');
        Cell('SXU', '', 'T', false, 'ip!Report 95011 is a processing-only report. Output cannot be rrX!R');
        Cell('SXX', '', '', true, 'ip!Report 95011 is a processing-only report. Output cannot be r+rX-!R-');
        Cell('SXW', '', '', true, 'ip!Report 95011 is a processing-only report. Output cannot be r+rX-!R-');
        Cell('SXS', '', '', true, 'ip!Report 95011 is a processing-only report. Output cannot be r+rX-!Report 95011 is a processing-only report. Output cannot be r-');
        Cell('SXq', '', '', true, 'ip!Report 95011 is a processing-only report. Output cannot be r+rX-H+q+.');
        Cell('SWo', '', '', true, 'ip!Report 95011 is a processing-only report. Output cannot be r+rW-!Rip+');
        Cell('SWo', '', 'T', false, 'ip!Report 95011 is a processing-only report. Output cannot be rrW!R');
        Cell('SWU', '', '', true, 'ip!Report 95011 is a processing-only report. Output cannot be r+rW-!Rip+');
        Cell('SWU', '', 'T', false, 'ip!Report 95011 is a processing-only report. Output cannot be rrW!R');
        Cell('SWX', '', '', true, 'ip!Report 95011 is a processing-only report. Output cannot be r+rW-!R-');
        Cell('SWW', '', '', true, 'ip!Report 95011 is a processing-only report. Output cannot be r+rW-!R-');
        Cell('SWS', '', '', true, 'ip!Report 95011 is a processing-only report. Output cannot be r+rW-!Report 95011 is a processing-only report. Output cannot be r-');
        Cell('SWq', '', '', true, 'ip!Report 95011 is a processing-only report. Output cannot be r+rW-H+q+.');
        Cell('SSo', '', '', true, 'ip!Report 95011 is a processing-only report. Output cannot be r+!Report 95011 is a processing-only report. Output cannot be r+H+oip+.');
        Cell('SSo', '', 'T', false, 'ip!Report 95011 is a processing-only report. Output cannot be r!Report 95011 is a processing-only report. Output cannot be rH!B');
        Cell('SSU', '', '', true, 'ip!Report 95011 is a processing-only report. Output cannot be r+!Report 95011 is a processing-only report. Output cannot be r+H+U+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Test3_5()
    begin
        Cell('qXo', '', '', true, 'ipH+q+rX-!Rip+');
        Cell('qXo', '', 'T', false, 'ipHqrX!R');
        Cell('qXU', '', '', true, 'ipH+q+rX-!Rip+');
        Cell('qXU', '', 'T', false, 'ipHqrX!R');
        Cell('qXX', '', '', true, 'ipH+q+rX-!R-');
        Cell('qXW', '', '', true, 'ipH+q+rX-!R-');
        Cell('qXS', '', '', true, 'ipH+q+rX-!Report 95011 is a processing-only report. Output cannot be r-');
        Cell('qXq', '', '', true, 'ipH+q+rX-H+q+.');
        Cell('qWo', '', '', true, 'ipH+q+rW-!Rip+');
        Cell('qWo', '', 'T', false, 'ipHqrW!R');
        Cell('qWU', '', '', true, 'ipH+q+rW-!Rip+');
        Cell('qWU', '', 'T', false, 'ipHqrW!R');
        Cell('qWX', '', '', true, 'ipH+q+rW-!R-');
        Cell('qWW', '', '', true, 'ipH+q+rW-!R-');
        Cell('qWS', '', '', true, 'ipH+q+rW-!Report 95011 is a processing-only report. Output cannot be r-');
        Cell('qWq', '', '', true, 'ipH+q+rW-H+q+.');
        Cell('qSo', '', '', true, 'ipH+q+!Report 95011 is a processing-only report. Output cannot be r+H+oip+.');
        Cell('qSo', '', 'T', false, 'ipHq!Report 95011 is a processing-only report. Output cannot be rH!B');
        Cell('qSU', '', '', true, 'ipH+q+!Report 95011 is a processing-only report. Output cannot be r+H+U+.');
        Cell('qSU', '', 'T', false, 'ipHq!Report 95011 is a processing-only report. Output cannot be rH!B');
        Cell('qSX', '', '', true, 'ipH+q+!Report 95011 is a processing-only report. Output cannot be r+rX-.');
        Cell('qSW', '', '', true, 'ipH+q+!Report 95011 is a processing-only report. Output cannot be r+rW-.');
        Cell('qSS', '', '', true, 'ipH+q+!Report 95011 is a processing-only report. Output cannot be r+!Report 95011 is a processing-only report. Output cannot be r+');
        Cell('qSq', '', '', true, 'ipH+q+!Report 95011 is a processing-only report. Output cannot be r+H+q+.');
        Cell('qqo', '', '', true, 'ipH+q+H+q+H+oip+.');
        Cell('qqo', '', 'T', false, 'ipHqHqH!B');
        Cell('qqU', '', '', true, 'ipH+q+H+q+H+U+.');
        Cell('qqU', '', 'T', false, 'ipHqHqH!B');
        Cell('qqX', '', '', true, 'ipH+q+H+q+rX-.');
        Cell('qqW', '', '', true, 'ipH+q+H+q+rW-.');
        Cell('qqS', '', '', true, 'ipH+q+H+q+!Report 95011 is a processing-only report. Output cannot be r+');
        Cell('qqq', '', '', true, 'ipH+q+H+q+H+q+.');
        Cell('qoo', '', '', true, 'ipH+q+H+oip+H+oip+.');
        Cell('qoo', '', 'T', false, 'ipHqHoipH!B');
        Cell('qoU', '', '', true, 'ipH+q+H+oip+H+U+.');
        Cell('qoU', '', 'T', false, 'ipHqHoipH!B');
        Cell('qoX', '', '', true, 'ipH+q+H+oip+rX-.');
        Cell('qoW', '', '', true, 'ipH+q+H+oip+rW-.');
        Cell('qoS', '', '', true, 'ipH+q+H+oip+!Report 95011 is a processing-only report. Output cannot be r+');
        Cell('qoq', '', '', true, 'ipH+q+H+oip+H+q+.');
        Cell('qUo', '', '', true, 'ipH+q+H+U+H+oip+.');
        Cell('qUo', '', 'T', false, 'ipHqHUH!B');
        Cell('qUU', '', '', true, 'ipH+q+H+U+H+U+.');
        Cell('qUU', '', 'T', false, 'ipHqHUH!B');
        Cell('qUX', '', '', true, 'ipH+q+H+U+rX-.');
        Cell('qUW', '', '', true, 'ipH+q+H+U+rW-.');
        Cell('qUS', '', '', true, 'ipH+q+H+U+!Report 95011 is a processing-only report. Output cannot be r+');
        Cell('qUq', '', '', true, 'ipH+q+H+U+H+q+.');
        Cell('oXo', '', '', true, 'ipH+oip+rX-!Rip+');
        Cell('oXo', '', 'T', false, 'ipHoiprX!R');
        Cell('oXU', '', '', true, 'ipH+oip+rX-!Rip+');
        Cell('oXU', '', 'T', false, 'ipHoiprX!R');
        Cell('oXX', '', '', true, 'ipH+oip+rX-!R-');
        Cell('oXW', '', '', true, 'ipH+oip+rX-!R-');
        Cell('oXS', '', '', true, 'ipH+oip+rX-!Report 95011 is a processing-only report. Output cannot be r-');
        Cell('oXq', '', '', true, 'ipH+oip+rX-H+q+.');
        Cell('oWo', '', '', true, 'ipH+oip+rW-!Rip+');
        Cell('oWo', '', 'T', false, 'ipHoiprW!R');
        Cell('oWU', '', '', true, 'ipH+oip+rW-!Rip+');
        Cell('oWU', '', 'T', false, 'ipHoiprW!R');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Test3_6()
    begin
        Cell('oWX', '', '', true, 'ipH+oip+rW-!R-');
        Cell('oWW', '', '', true, 'ipH+oip+rW-!R-');
        Cell('oWS', '', '', true, 'ipH+oip+rW-!Report 95011 is a processing-only report. Output cannot be r-');
        Cell('oWq', '', '', true, 'ipH+oip+rW-H+q+.');
        Cell('oSo', '', '', true, 'ipH+oip+!Report 95011 is a processing-only report. Output cannot be r+H+oip+.');
        Cell('oSo', '', 'T', false, 'ipHoip!Report 95011 is a processing-only report. Output cannot be rH!B');
        Cell('oSU', '', '', true, 'ipH+oip+!Report 95011 is a processing-only report. Output cannot be r+H+U+.');
        Cell('oSU', '', 'T', false, 'ipHoip!Report 95011 is a processing-only report. Output cannot be rH!B');
        Cell('oSX', '', '', true, 'ipH+oip+!Report 95011 is a processing-only report. Output cannot be r+rX-.');
        Cell('oSW', '', '', true, 'ipH+oip+!Report 95011 is a processing-only report. Output cannot be r+rW-.');
        Cell('oSS', '', '', true, 'ipH+oip+!Report 95011 is a processing-only report. Output cannot be r+!Report 95011 is a processing-only report. Output cannot be r+');
        Cell('oSq', '', '', true, 'ipH+oip+!Report 95011 is a processing-only report. Output cannot be r+H+q+.');
        Cell('oqo', '', '', true, 'ipH+oip+H+q+H+oip+.');
        Cell('oqo', '', 'T', false, 'ipHoipHqH!B');
        Cell('oqU', '', '', true, 'ipH+oip+H+q+H+U+.');
        Cell('oqU', '', 'T', false, 'ipHoipHqH!B');
        Cell('oqX', '', '', true, 'ipH+oip+H+q+rX-.');
        Cell('oqW', '', '', true, 'ipH+oip+H+q+rW-.');
        Cell('oqS', '', '', true, 'ipH+oip+H+q+!Report 95011 is a processing-only report. Output cannot be r+');
        Cell('oqq', '', '', true, 'ipH+oip+H+q+H+q+.');
        Cell('ooo', '', '', true, 'ipH+oip+H+oip+H+oip+.');
        Cell('ooo', '', 'T', false, 'ipHoipHoipH!B');
        Cell('ooU', '', '', true, 'ipH+oip+H+oip+H+U+.');
        Cell('ooU', '', 'T', false, 'ipHoipHoipH!B');
        Cell('ooX', '', '', true, 'ipH+oip+H+oip+rX-.');
        Cell('ooW', '', '', true, 'ipH+oip+H+oip+rW-.');
        Cell('ooS', '', '', true, 'ipH+oip+H+oip+!Report 95011 is a processing-only report. Output cannot be r+');
        Cell('ooq', '', '', true, 'ipH+oip+H+oip+H+q+.');
        Cell('oUo', '', '', true, 'ipH+oip+H+U+H+oip+.');
        Cell('oUo', '', 'T', false, 'ipHoipHUH!B');
        Cell('oUU', '', '', true, 'ipH+oip+H+U+H+U+.');
        Cell('oUU', '', 'T', false, 'ipHoipHUH!B');
        Cell('oUX', '', '', true, 'ipH+oip+H+U+rX-.');
        Cell('oUW', '', '', true, 'ipH+oip+H+U+rW-.');
        Cell('oUS', '', '', true, 'ipH+oip+H+U+!Report 95011 is a processing-only report. Output cannot be r+');
        Cell('oUq', '', '', true, 'ipH+oip+H+U+H+q+.');
        Cell('UXo', '', '', true, 'ipH+U+rX-!Rip+');
        Cell('UXo', '', 'T', false, 'ipHUrX!R');
        Cell('UXU', '', '', true, 'ipH+U+rX-!Rip+');
        Cell('UXU', '', 'T', false, 'ipHUrX!R');
        Cell('UXX', '', '', true, 'ipH+U+rX-!R-');
        Cell('UXW', '', '', true, 'ipH+U+rX-!R-');
        Cell('UXS', '', '', true, 'ipH+U+rX-!Report 95011 is a processing-only report. Output cannot be r-');
        Cell('UXq', '', '', true, 'ipH+U+rX-H+q+.');
        Cell('UWo', '', '', true, 'ipH+U+rW-!Rip+');
        Cell('UWo', '', 'T', false, 'ipHUrW!R');
        Cell('UWU', '', '', true, 'ipH+U+rW-!Rip+');
        Cell('UWU', '', 'T', false, 'ipHUrW!R');
        Cell('UWX', '', '', true, 'ipH+U+rW-!R-');
        Cell('UWW', '', '', true, 'ipH+U+rW-!R-');
        Cell('UWS', '', '', true, 'ipH+U+rW-!Report 95011 is a processing-only report. Output cannot be r-');
        Cell('UWq', '', '', true, 'ipH+U+rW-H+q+.');
        Cell('USo', '', '', true, 'ipH+U+!Report 95011 is a processing-only report. Output cannot be r+H+oip+.');
        Cell('USo', '', 'T', false, 'ipHU!Report 95011 is a processing-only report. Output cannot be rH!B');
        Cell('USU', '', '', true, 'ipH+U+!Report 95011 is a processing-only report. Output cannot be r+H+U+.');
        Cell('USU', '', 'T', false, 'ipHU!Report 95011 is a processing-only report. Output cannot be rH!B');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Test3_7()
    begin
        Cell('Uqo', '', '', true, 'ipH+U+H+q+H+oip+.');
        Cell('Uqo', '', 'T', false, 'ipHUHqH!B');
        Cell('UqU', '', '', true, 'ipH+U+H+q+H+U+.');
        Cell('UqU', '', 'T', false, 'ipHUHqH!B');
        Cell('UqX', '', '', true, 'ipH+U+H+q+rX-.');
        Cell('UqW', '', '', true, 'ipH+U+H+q+rW-.');
        Cell('UqS', '', '', true, 'ipH+U+H+q+!Report 95011 is a processing-only report. Output cannot be r+');
        Cell('Uqq', '', '', true, 'ipH+U+H+q+H+q+.');
        Cell('Uoo', '', '', true, 'ipH+U+H+oip+H+oip+.');
        Cell('Uoo', '', 'T', false, 'ipHUHoipH!B');
        Cell('UoU', '', '', true, 'ipH+U+H+oip+H+U+.');
        Cell('UoU', '', 'T', false, 'ipHUHoipH!B');
        Cell('UoX', '', '', true, 'ipH+U+H+oip+rX-.');
        Cell('UoW', '', '', true, 'ipH+U+H+oip+rW-.');
        Cell('UoS', '', '', true, 'ipH+U+H+oip+!Report 95011 is a processing-only report. Output cannot be r+');
        Cell('Uoq', '', '', true, 'ipH+U+H+oip+H+q+.');
        Cell('UUo', '', '', true, 'ipH+U+H+U+H+oip+.');
        Cell('UUo', '', 'T', false, 'ipHUHUH!B');
        Cell('UUU', '', '', true, 'ipH+U+H+U+H+U+.');
        Cell('UUU', '', 'T', false, 'ipHUHUH!B');
        Cell('UUX', '', '', true, 'ipH+U+H+U+rX-.');
        Cell('UUW', '', '', true, 'ipH+U+H+U+rW-.');
        Cell('UUS', '', '', true, 'ipH+U+H+U+!Report 95011 is a processing-only report. Output cannot be r+');
        Cell('UUq', '', '', true, 'ipH+U+H+U+H+q+.');
        Cell('X1o', '', '', true, 'iprX-1+H+oip+.');
        Cell('X1o', '', 'T', false, 'iprX1H!B');
        Cell('X1U', '', '', true, 'iprX-1+H+U+.');
        Cell('X1U', '', 'T', false, 'iprX1H!B');
        Cell('X1X', '', '', true, 'iprX-1+!R-');
        Cell('X1W', '', '', true, 'iprX-1+!R-');
        Cell('X1S', '', '', true, 'iprX-1+!Report 95011 is a processing-only report. Output cannot be r+');
        Cell('X1q', '', '', true, 'iprX-1+H+q+.');
        Cell('X0o', '', '', true, 'iprX-0-!Rip+');
        Cell('X0o', '', 'T', false, 'iprX0!R');
        Cell('X0U', '', '', true, 'iprX-0-!Rip+');
        Cell('X0U', '', 'T', false, 'iprX0!R');
        Cell('X0X', '', '', true, 'iprX-0-!R-');
        Cell('X0W', '', '', true, 'iprX-0-!R-');
        Cell('X0S', '', '', true, 'iprX-0-!Report 95011 is a processing-only report. Output cannot be r-');
        Cell('X0q', '', '', true, 'iprX-0-H+q+.');
        Cell('W1o', '', '', true, 'iprW-1+H+oip+.');
        Cell('W1o', '', 'T', false, 'iprW1H!B');
        Cell('W1U', '', '', true, 'iprW-1+H+U+.');
        Cell('W1U', '', 'T', false, 'iprW1H!B');
        Cell('W1X', '', '', true, 'iprW-1+!R-');
        Cell('W1W', '', '', true, 'iprW-1+!R-');
        Cell('W1S', '', '', true, 'iprW-1+!Report 95011 is a processing-only report. Output cannot be r+');
        Cell('W1q', '', '', true, 'iprW-1+H+q+.');
        Cell('W0o', '', '', true, 'iprW-0-!Rip+');
        Cell('W0o', '', 'T', false, 'iprW0!R');
        Cell('W0U', '', '', true, 'iprW-0-!Rip+');
        Cell('W0U', '', 'T', false, 'iprW0!R');
        Cell('W0X', '', '', true, 'iprW-0-!R-');
        Cell('W0W', '', '', true, 'iprW-0-!R-');
        Cell('W0S', '', '', true, 'iprW-0-!Report 95011 is a processing-only report. Output cannot be r-');
        Cell('W0q', '', '', true, 'iprW-0-H+q+.');
        Cell('S1o', '', '', true, 'ip!Report 95011 is a processing-only report. Output cannot be r+1+H+oip+.');
        Cell('S1o', '', 'T', false, 'ip!Report 95011 is a processing-only report. Output cannot be r1H!B');
        Cell('S1U', '', '', true, 'ip!Report 95011 is a processing-only report. Output cannot be r+1+H+U+.');
        Cell('S1U', '', 'T', false, 'ip!Report 95011 is a processing-only report. Output cannot be r1H!B');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Test3_8()
    begin
        Cell('S1X', '', '', true, 'ip!Report 95011 is a processing-only report. Output cannot be r+1+rX-.');
        Cell('S1W', '', '', true, 'ip!Report 95011 is a processing-only report. Output cannot be r+1+rW-.');
        Cell('S1S', '', '', true, 'ip!Report 95011 is a processing-only report. Output cannot be r+1+!Report 95011 is a processing-only report. Output cannot be r+');
        Cell('S1q', '', '', true, 'ip!Report 95011 is a processing-only report. Output cannot be r+1+H+q+.');
        Cell('S0o', '', '', true, 'ip!Report 95011 is a processing-only report. Output cannot be r+0-roip+.');
        Cell('S0o', '', 'T', false, 'ip!Report 95011 is a processing-only report. Output cannot be r0ro.');
        Cell('S0U', '', '', true, 'ip!Report 95011 is a processing-only report. Output cannot be r+0-rU-.');
        Cell('S0U', '', 'T', false, 'ip!Report 95011 is a processing-only report. Output cannot be r0rU.');
        Cell('S0X', '', '', true, 'ip!Report 95011 is a processing-only report. Output cannot be r+0-rX-.');
        Cell('S0W', '', '', true, 'ip!Report 95011 is a processing-only report. Output cannot be r+0-rW-.');
        Cell('S0S', '', '', true, 'ip!Report 95011 is a processing-only report. Output cannot be r+0-!Report 95011 is a processing-only report. Output cannot be r-');
        Cell('S0q', '', '', true, 'ip!Report 95011 is a processing-only report. Output cannot be r+0-H+q+.');
        Cell('q1o', '', '', true, 'ipH+q+1+H+oip+.');
        Cell('q1o', '', 'T', false, 'ipHq1H!B');
        Cell('q1U', '', '', true, 'ipH+q+1+H+U+.');
        Cell('q1U', '', 'T', false, 'ipHq1H!B');
        Cell('q1X', '', '', true, 'ipH+q+1+rX-.');
        Cell('q1W', '', '', true, 'ipH+q+1+rW-.');
        Cell('q1S', '', '', true, 'ipH+q+1+!Report 95011 is a processing-only report. Output cannot be r+');
        Cell('q1q', '', '', true, 'ipH+q+1+H+q+.');
        Cell('q0o', '', '', true, 'ipH+q+0-roip+.');
        Cell('q0o', '', 'T', false, 'ipHq0ro.');
        Cell('q0U', '', '', true, 'ipH+q+0-rU-.');
        Cell('q0U', '', 'T', false, 'ipHq0rU.');
        Cell('q0X', '', '', true, 'ipH+q+0-rX-.');
        Cell('q0W', '', '', true, 'ipH+q+0-rW-.');
        Cell('q0S', '', '', true, 'ipH+q+0-!Report 95011 is a processing-only report. Output cannot be r-');
        Cell('q0q', '', '', true, 'ipH+q+0-H+q+.');
        Cell('o1o', '', '', true, 'ipH+oip+1+H+oip+.');
        Cell('o1o', '', 'T', false, 'ipHoip1H!B');
        Cell('o1U', '', '', true, 'ipH+oip+1+H+U+.');
        Cell('o1U', '', 'T', false, 'ipHoip1H!B');
        Cell('o1X', '', '', true, 'ipH+oip+1+rX-.');
        Cell('o1W', '', '', true, 'ipH+oip+1+rW-.');
        Cell('o1S', '', '', true, 'ipH+oip+1+!Report 95011 is a processing-only report. Output cannot be r+');
        Cell('o1q', '', '', true, 'ipH+oip+1+H+q+.');
        Cell('o0o', '', '', true, 'ipH+oip+0-roip+.');
        Cell('o0o', '', 'T', false, 'ipHoip0ro.');
        Cell('o0U', '', '', true, 'ipH+oip+0-rU-.');
        Cell('o0U', '', 'T', false, 'ipHoip0rU.');
        Cell('o0X', '', '', true, 'ipH+oip+0-rX-.');
        Cell('o0W', '', '', true, 'ipH+oip+0-rW-.');
        Cell('o0S', '', '', true, 'ipH+oip+0-!Report 95011 is a processing-only report. Output cannot be r-');
        Cell('o0q', '', '', true, 'ipH+oip+0-H+q+.');
        Cell('U1o', '', '', true, 'ipH+U+1+H+oip+.');
        Cell('U1o', '', 'T', false, 'ipHU1H!B');
        Cell('U1U', '', '', true, 'ipH+U+1+H+U+.');
        Cell('U1U', '', 'T', false, 'ipHU1H!B');
        Cell('U1X', '', '', true, 'ipH+U+1+rX-.');
        Cell('U1W', '', '', true, 'ipH+U+1+rW-.');
        Cell('U1S', '', '', true, 'ipH+U+1+!Report 95011 is a processing-only report. Output cannot be r+');
        Cell('U1q', '', '', true, 'ipH+U+1+H+q+.');
        Cell('U0o', '', '', true, 'ipH+U+0-roip+.');
        Cell('U0o', '', 'T', false, 'ipHU0ro.');
        Cell('U0U', '', '', true, 'ipH+U+0-rU-.');
        Cell('U0U', '', 'T', false, 'ipHU0rU.');
        Cell('U0X', '', '', true, 'ipH+U+0-rX-.');
        Cell('U0W', '', '', true, 'ipH+U+0-rW-.');
        Cell('U0S', '', '', true, 'ipH+U+0-!Report 95011 is a processing-only report. Output cannot be r-');
        Cell('U0q', '', '', true, 'ipH+U+0-H+q+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Handed3_n_1()
    begin
        Cell('n', '1Xo', '', true, 'ipH+1+rX-!Rip+');
        Cell('n', '1Xo', 'H', false, 'ipH1rX!R');
        Cell('n', '1XU', '', true, 'ipH+1+rX-!Rip+');
        Cell('n', '1XU', 'H', false, 'ipH1rX!R');
        Cell('n', '1XX', '', true, 'ipH+1+rX-!Rip+');
        Cell('n', '1XW', '', true, 'ipH+1+rX-!Rip+');
        Cell('n', '1XS', '', true, 'ipH+1+rX-!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', '1Xq', '', true, 'ipH+1+rX-H+q+nip+.');
        Cell('n', '1Wo', '', true, 'ipH+1+rW-!Rip+');
        Cell('n', '1Wo', 'H', false, 'ipH1rW!R');
        Cell('n', '1WU', '', true, 'ipH+1+rW-!Rip+');
        Cell('n', '1WU', 'H', false, 'ipH1rW!R');
        Cell('n', '1WX', '', true, 'ipH+1+rW-!Rip+');
        Cell('n', '1WW', '', true, 'ipH+1+rW-!Rip+');
        Cell('n', '1WS', '', true, 'ipH+1+rW-!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', '1Wq', '', true, 'ipH+1+rW-H+q+nip+.');
        Cell('n', '1So', '', true, 'ipH+1+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', '1So', 'H', false, 'ipH1!Report 95011 is a processing-only report. Output cannot be r');
        Cell('n', '1SU', '', true, 'ipH+1+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', '1SU', 'H', false, 'ipH1!Report 95011 is a processing-only report. Output cannot be r');
        Cell('n', '1SX', '', true, 'ipH+1+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', '1SW', '', true, 'ipH+1+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', '1SS', '', true, 'ipH+1+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', '1Sq', '', true, 'ipH+1+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', '1qo', '', true, 'ipH+1+H+q+H+oip+nip+.');
        Cell('n', '1qo', 'H', false, 'ipH1HqH!B');
        Cell('n', '1qU', '', true, 'ipH+1+H+q+H+U+nip+.');
        Cell('n', '1qU', 'H', false, 'ipH1HqH!B');
        Cell('n', '1qX', '', true, 'ipH+1+H+q+rX-nip+.');
        Cell('n', '1qW', '', true, 'ipH+1+H+q+rW-nip+.');
        Cell('n', '1qS', '', true, 'ipH+1+H+q+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', '1qq', '', true, 'ipH+1+H+q+H+q+nip+.');
        Cell('n', '1oo', '', true, 'ipH+1+H+oip+H+oip+nip+.');
        Cell('n', '1oo', 'H', false, 'ipH1HoipH!B');
        Cell('n', '1oU', '', true, 'ipH+1+H+oip+H+U+nip+.');
        Cell('n', '1oU', 'H', false, 'ipH1HoipH!B');
        Cell('n', '1oX', '', true, 'ipH+1+H+oip+rX-nip+.');
        Cell('n', '1oW', '', true, 'ipH+1+H+oip+rW-nip+.');
        Cell('n', '1oS', '', true, 'ipH+1+H+oip+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', '1oq', '', true, 'ipH+1+H+oip+H+q+nip+.');
        Cell('n', '1Uo', '', true, 'ipH+1+H+U+H+oip+nip+.');
        Cell('n', '1Uo', 'H', false, 'ipH1HUH!B');
        Cell('n', '1UU', '', true, 'ipH+1+H+U+H+U+nip+.');
        Cell('n', '1UU', 'H', false, 'ipH1HUH!B');
        Cell('n', '1UX', '', true, 'ipH+1+H+U+rX-nip+.');
        Cell('n', '1UW', '', true, 'ipH+1+H+U+rW-nip+.');
        Cell('n', '1US', '', true, 'ipH+1+H+U+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', '1Uq', '', true, 'ipH+1+H+U+H+q+nip+.');
        Cell('n', '0Xo', '', true, 'ipH+0-rX-!Rip+');
        Cell('n', '0Xo', 'H', false, 'ipH0rX!R');
        Cell('n', '0XU', '', true, 'ipH+0-rX-!Rip+');
        Cell('n', '0XU', 'H', false, 'ipH0rX!R');
        Cell('n', '0XX', '', true, 'ipH+0-rX-!Rip+');
        Cell('n', '0XW', '', true, 'ipH+0-rX-!Rip+');
        Cell('n', '0XS', '', true, 'ipH+0-rX-!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', '0Xq', '', true, 'ipH+0-rX-H+q+nip+.');
        Cell('n', '0Wo', '', true, 'ipH+0-rW-!Rip+');
        Cell('n', '0Wo', 'H', false, 'ipH0rW!R');
        Cell('n', '0WU', '', true, 'ipH+0-rW-!Rip+');
        Cell('n', '0WU', 'H', false, 'ipH0rW!R');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Handed3_n_2()
    begin
        Cell('n', '0WX', '', true, 'ipH+0-rW-!Rip+');
        Cell('n', '0WW', '', true, 'ipH+0-rW-!Rip+');
        Cell('n', '0WS', '', true, 'ipH+0-rW-!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', '0Wq', '', true, 'ipH+0-rW-H+q+nip+.');
        Cell('n', '0So', '', true, 'ipH+0-!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', '0So', 'H', false, 'ipH0!Report 95011 is a processing-only report. Output cannot be r');
        Cell('n', '0SU', '', true, 'ipH+0-!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', '0SU', 'H', false, 'ipH0!Report 95011 is a processing-only report. Output cannot be r');
        Cell('n', '0SX', '', true, 'ipH+0-!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', '0SW', '', true, 'ipH+0-!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', '0SS', '', true, 'ipH+0-!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', '0Sq', '', true, 'ipH+0-!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', '0qo', '', true, 'ipH+0-H+q+H+oip+nip+.');
        Cell('n', '0qo', 'H', false, 'ipH0HqH!B');
        Cell('n', '0qU', '', true, 'ipH+0-H+q+H+U+nip+.');
        Cell('n', '0qU', 'H', false, 'ipH0HqH!B');
        Cell('n', '0qX', '', true, 'ipH+0-H+q+rX-nip+.');
        Cell('n', '0qW', '', true, 'ipH+0-H+q+rW-nip+.');
        Cell('n', '0qS', '', true, 'ipH+0-H+q+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', '0qq', '', true, 'ipH+0-H+q+H+q+nip+.');
        Cell('n', '0oo', '', true, 'ipH+0-roip+H+oip+nip+.');
        Cell('n', '0oo', 'H', false, 'ipH0roipH!B');
        Cell('n', '0oU', '', true, 'ipH+0-roip+H+U+nip+.');
        Cell('n', '0oU', 'H', false, 'ipH0roipH!B');
        Cell('n', '0oX', '', true, 'ipH+0-roip+rX-nip+.');
        Cell('n', '0oW', '', true, 'ipH+0-roip+rW-nip+.');
        Cell('n', '0oS', '', true, 'ipH+0-roip+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', '0oq', '', true, 'ipH+0-roip+H+q+nip+.');
        Cell('n', '0Uo', '', true, 'ipH+0-rU-!Rip+');
        Cell('n', '0Uo', 'H', false, 'ipH0rU!R');
        Cell('n', '0UU', '', true, 'ipH+0-rU-!Rip+');
        Cell('n', '0UU', 'H', false, 'ipH0rU!R');
        Cell('n', '0UX', '', true, 'ipH+0-rU-!Rip+');
        Cell('n', '0UW', '', true, 'ipH+0-rU-!Rip+');
        Cell('n', '0US', '', true, 'ipH+0-rU-!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', '0Uq', '', true, 'ipH+0-rU-H+q+nip+.');
        Cell('n', 'XXo', '', true, 'ipH+rX-!Rip+');
        Cell('n', 'XXo', 'H', false, 'ipHrX!R');
        Cell('n', 'XXU', '', true, 'ipH+rX-!Rip+');
        Cell('n', 'XXU', 'H', false, 'ipHrX!R');
        Cell('n', 'XXX', '', true, 'ipH+rX-!Rip+');
        Cell('n', 'XXW', '', true, 'ipH+rX-!Rip+');
        Cell('n', 'XXS', '', true, 'ipH+rX-!Rip+');
        Cell('n', 'XXq', '', true, 'ipH+rX-!Rip+');
        Cell('n', 'XWo', '', true, 'ipH+rX-!Rip+');
        Cell('n', 'XWo', 'H', false, 'ipHrX!R');
        Cell('n', 'XWU', '', true, 'ipH+rX-!Rip+');
        Cell('n', 'XWU', 'H', false, 'ipHrX!R');
        Cell('n', 'XWX', '', true, 'ipH+rX-!Rip+');
        Cell('n', 'XWW', '', true, 'ipH+rX-!Rip+');
        Cell('n', 'XWS', '', true, 'ipH+rX-!Rip+');
        Cell('n', 'XWq', '', true, 'ipH+rX-!Rip+');
        Cell('n', 'XSo', '', true, 'ipH+rX-!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'XSo', 'H', false, 'ipHrX!Report 95011 is a processing-only report. Output cannot be r');
        Cell('n', 'XSU', '', true, 'ipH+rX-!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'XSU', 'H', false, 'ipHrX!Report 95011 is a processing-only report. Output cannot be r');
        Cell('n', 'XSX', '', true, 'ipH+rX-!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'XSW', '', true, 'ipH+rX-!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'XSS', '', true, 'ipH+rX-!Report 95011 is a processing-only report. Output cannot be rip+');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Handed3_n_3()
    begin
        Cell('n', 'Xqo', '', true, 'ipH+rX-H+q+H+oip+nip+.');
        Cell('n', 'Xqo', 'H', false, 'ipHrXHqH!B');
        Cell('n', 'XqU', '', true, 'ipH+rX-H+q+H+U+nip+.');
        Cell('n', 'XqU', 'H', false, 'ipHrXHqH!B');
        Cell('n', 'XqX', '', true, 'ipH+rX-H+q+!Rip+');
        Cell('n', 'XqW', '', true, 'ipH+rX-H+q+!Rip+');
        Cell('n', 'XqS', '', true, 'ipH+rX-H+q+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'Xqq', '', true, 'ipH+rX-H+q+H+q+nip+.');
        Cell('n', 'Xoo', '', true, 'ipH+rX-!Rip+');
        Cell('n', 'Xoo', 'H', false, 'ipHrX!R');
        Cell('n', 'XoU', '', true, 'ipH+rX-!Rip+');
        Cell('n', 'XoU', 'H', false, 'ipHrX!R');
        Cell('n', 'XoX', '', true, 'ipH+rX-!Rip+');
        Cell('n', 'XoW', '', true, 'ipH+rX-!Rip+');
        Cell('n', 'XoS', '', true, 'ipH+rX-!Rip+');
        Cell('n', 'Xoq', '', true, 'ipH+rX-!Rip+');
        Cell('n', 'XUo', '', true, 'ipH+rX-!Rip+');
        Cell('n', 'XUo', 'H', false, 'ipHrX!R');
        Cell('n', 'XUU', '', true, 'ipH+rX-!Rip+');
        Cell('n', 'XUU', 'H', false, 'ipHrX!R');
        Cell('n', 'XUX', '', true, 'ipH+rX-!Rip+');
        Cell('n', 'XUW', '', true, 'ipH+rX-!Rip+');
        Cell('n', 'XUS', '', true, 'ipH+rX-!Rip+');
        Cell('n', 'XUq', '', true, 'ipH+rX-!Rip+');
        Cell('n', 'WXo', '', true, 'ipH+rW-!Rip+');
        Cell('n', 'WXo', 'H', false, 'ipHrW!R');
        Cell('n', 'WXU', '', true, 'ipH+rW-!Rip+');
        Cell('n', 'WXU', 'H', false, 'ipHrW!R');
        Cell('n', 'WXX', '', true, 'ipH+rW-!Rip+');
        Cell('n', 'WXW', '', true, 'ipH+rW-!Rip+');
        Cell('n', 'WXS', '', true, 'ipH+rW-!Rip+');
        Cell('n', 'WXq', '', true, 'ipH+rW-!Rip+');
        Cell('n', 'WWo', '', true, 'ipH+rW-!Rip+');
        Cell('n', 'WWo', 'H', false, 'ipHrW!R');
        Cell('n', 'WWU', '', true, 'ipH+rW-!Rip+');
        Cell('n', 'WWU', 'H', false, 'ipHrW!R');
        Cell('n', 'WWX', '', true, 'ipH+rW-!Rip+');
        Cell('n', 'WWW', '', true, 'ipH+rW-!Rip+');
        Cell('n', 'WWS', '', true, 'ipH+rW-!Rip+');
        Cell('n', 'WWq', '', true, 'ipH+rW-!Rip+');
        Cell('n', 'WSo', '', true, 'ipH+rW-!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'WSo', 'H', false, 'ipHrW!Report 95011 is a processing-only report. Output cannot be r');
        Cell('n', 'WSU', '', true, 'ipH+rW-!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'WSU', 'H', false, 'ipHrW!Report 95011 is a processing-only report. Output cannot be r');
        Cell('n', 'WSX', '', true, 'ipH+rW-!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'WSW', '', true, 'ipH+rW-!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'WSS', '', true, 'ipH+rW-!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'WSq', '', true, 'ipH+rW-!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'Wqo', '', true, 'ipH+rW-H+q+H+oip+nip+.');
        Cell('n', 'Wqo', 'H', false, 'ipHrWHqH!B');
        Cell('n', 'WqU', '', true, 'ipH+rW-H+q+H+U+nip+.');
        Cell('n', 'WqU', 'H', false, 'ipHrWHqH!B');
        Cell('n', 'WqX', '', true, 'ipH+rW-H+q+!Rip+');
        Cell('n', 'WqW', '', true, 'ipH+rW-H+q+!Rip+');
        Cell('n', 'WqS', '', true, 'ipH+rW-H+q+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'Wqq', '', true, 'ipH+rW-H+q+H+q+nip+.');
        Cell('n', 'Woo', '', true, 'ipH+rW-!Rip+');
        Cell('n', 'Woo', 'H', false, 'ipHrW!R');
        Cell('n', 'WoU', '', true, 'ipH+rW-!Rip+');
        Cell('n', 'WoU', 'H', false, 'ipHrW!R');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Handed3_n_4()
    begin
        Cell('n', 'WoX', '', true, 'ipH+rW-!Rip+');
        Cell('n', 'WoW', '', true, 'ipH+rW-!Rip+');
        Cell('n', 'WoS', '', true, 'ipH+rW-!Rip+');
        Cell('n', 'Woq', '', true, 'ipH+rW-!Rip+');
        Cell('n', 'WUo', '', true, 'ipH+rW-!Rip+');
        Cell('n', 'WUo', 'H', false, 'ipHrW!R');
        Cell('n', 'WUU', '', true, 'ipH+rW-!Rip+');
        Cell('n', 'WUU', 'H', false, 'ipHrW!R');
        Cell('n', 'WUX', '', true, 'ipH+rW-!Rip+');
        Cell('n', 'WUW', '', true, 'ipH+rW-!Rip+');
        Cell('n', 'WUS', '', true, 'ipH+rW-!Rip+');
        Cell('n', 'WUq', '', true, 'ipH+rW-!Rip+');
        Cell('n', 'SXo', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'SXo', 'H', false, 'ipH!Report 95011 is a processing-only report. Output cannot be r');
        Cell('n', 'SXU', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'SXU', 'H', false, 'ipH!Report 95011 is a processing-only report. Output cannot be r');
        Cell('n', 'SXX', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'SXW', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'SXS', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'SXq', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'SWo', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'SWo', 'H', false, 'ipH!Report 95011 is a processing-only report. Output cannot be r');
        Cell('n', 'SWU', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'SWU', 'H', false, 'ipH!Report 95011 is a processing-only report. Output cannot be r');
        Cell('n', 'SWX', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'SWW', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'SWS', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'SWq', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'SSo', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'SSo', 'H', false, 'ipH!Report 95011 is a processing-only report. Output cannot be r');
        Cell('n', 'SSU', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'SSU', 'H', false, 'ipH!Report 95011 is a processing-only report. Output cannot be r');
        Cell('n', 'SSX', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'SSW', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'SSS', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'SSq', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'Sqo', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'Sqo', 'H', false, 'ipH!Report 95011 is a processing-only report. Output cannot be r');
        Cell('n', 'SqU', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Handed3_n_5()
    begin
        Cell('n', 'qXo', '', true, 'ipH+H+q+rX-!Rip+');
        Cell('n', 'qXo', 'H', false, 'ipHHqrX!R');
        Cell('n', 'qXU', '', true, 'ipH+H+q+rX-!Rip+');
        Cell('n', 'qXU', 'H', false, 'ipHHqrX!R');
        Cell('n', 'qXX', '', true, 'ipH+H+q+rX-!Rip+');
        Cell('n', 'qXW', '', true, 'ipH+H+q+rX-!Rip+');
        Cell('n', 'qXS', '', true, 'ipH+H+q+rX-!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'qXq', '', true, 'ipH+H+q+rX-H+q+nip+.');
        Cell('n', 'qWo', '', true, 'ipH+H+q+rW-!Rip+');
        Cell('n', 'qWo', 'H', false, 'ipHHqrW!R');
        Cell('n', 'qWU', '', true, 'ipH+H+q+rW-!Rip+');
        Cell('n', 'qWU', 'H', false, 'ipHHqrW!R');
        Cell('n', 'qWX', '', true, 'ipH+H+q+rW-!Rip+');
        Cell('n', 'qWW', '', true, 'ipH+H+q+rW-!Rip+');
        Cell('n', 'qWS', '', true, 'ipH+H+q+rW-!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'qWq', '', true, 'ipH+H+q+rW-H+q+nip+.');
        Cell('n', 'qSo', '', true, 'ipH+H+q+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'qSo', 'H', false, 'ipHHq!Report 95011 is a processing-only report. Output cannot be r');
        Cell('n', 'qSU', '', true, 'ipH+H+q+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'qSU', 'H', false, 'ipHHq!Report 95011 is a processing-only report. Output cannot be r');
        Cell('n', 'qSX', '', true, 'ipH+H+q+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'qSW', '', true, 'ipH+H+q+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'qSS', '', true, 'ipH+H+q+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'qSq', '', true, 'ipH+H+q+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'qqo', '', true, 'ipH+H+q+H+q+H+oip+nip+.');
        Cell('n', 'qqo', 'H', false, 'ipHHqHqH!B');
        Cell('n', 'qqU', '', true, 'ipH+H+q+H+q+H+U+nip+.');
        Cell('n', 'qqU', 'H', false, 'ipHHqHqH!B');
        Cell('n', 'qqX', '', true, 'ipH+H+q+H+q+rX-nip+.');
        Cell('n', 'qqW', '', true, 'ipH+H+q+H+q+rW-nip+.');
        Cell('n', 'qqS', '', true, 'ipH+H+q+H+q+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'qqq', '', true, 'ipH+H+q+H+q+H+q+nip+.');
        Cell('n', 'qoo', '', true, 'ipH+H+q+H+oip+H+oip+nip+.');
        Cell('n', 'qoo', 'H', false, 'ipHHqHoipH!B');
        Cell('n', 'qoU', '', true, 'ipH+H+q+H+oip+H+U+nip+.');
        Cell('n', 'qoU', 'H', false, 'ipHHqHoipH!B');
        Cell('n', 'qoX', '', true, 'ipH+H+q+H+oip+rX-nip+.');
        Cell('n', 'qoW', '', true, 'ipH+H+q+H+oip+rW-nip+.');
        Cell('n', 'qoS', '', true, 'ipH+H+q+H+oip+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'qoq', '', true, 'ipH+H+q+H+oip+H+q+nip+.');
        Cell('n', 'qUo', '', true, 'ipH+H+q+H+U+H+oip+nip+.');
        Cell('n', 'qUo', 'H', false, 'ipHHqHUH!B');
        Cell('n', 'qUU', '', true, 'ipH+H+q+H+U+H+U+nip+.');
        Cell('n', 'qUU', 'H', false, 'ipHHqHUH!B');
        Cell('n', 'qUX', '', true, 'ipH+H+q+H+U+rX-nip+.');
        Cell('n', 'qUW', '', true, 'ipH+H+q+H+U+rW-nip+.');
        Cell('n', 'qUS', '', true, 'ipH+H+q+H+U+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'qUq', '', true, 'ipH+H+q+H+U+H+q+nip+.');
        Cell('n', 'oXo', '', true, 'ipH+H+oip+rX-!Rip+');
        Cell('n', 'oXo', 'H', false, 'ipHHoiprX!R');
        Cell('n', 'oXU', '', true, 'ipH+H+oip+rX-!Rip+');
        Cell('n', 'oXU', 'H', false, 'ipHHoiprX!R');
        Cell('n', 'oXX', '', true, 'ipH+H+oip+rX-!Rip+');
        Cell('n', 'oXW', '', true, 'ipH+H+oip+rX-!Rip+');
        Cell('n', 'oXS', '', true, 'ipH+H+oip+rX-!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'oXq', '', true, 'ipH+H+oip+rX-H+q+nip+.');
        Cell('n', 'oWo', '', true, 'ipH+H+oip+rW-!Rip+');
        Cell('n', 'oWo', 'H', false, 'ipHHoiprW!R');
        Cell('n', 'oWU', '', true, 'ipH+H+oip+rW-!Rip+');
        Cell('n', 'oWU', 'H', false, 'ipHHoiprW!R');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Handed3_n_6()
    begin
        Cell('n', 'oWX', '', true, 'ipH+H+oip+rW-!Rip+');
        Cell('n', 'oWW', '', true, 'ipH+H+oip+rW-!Rip+');
        Cell('n', 'oWS', '', true, 'ipH+H+oip+rW-!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'oWq', '', true, 'ipH+H+oip+rW-H+q+nip+.');
        Cell('n', 'oSo', '', true, 'ipH+H+oip+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'oSo', 'H', false, 'ipHHoip!Report 95011 is a processing-only report. Output cannot be r');
        Cell('n', 'oSU', '', true, 'ipH+H+oip+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'oSU', 'H', false, 'ipHHoip!Report 95011 is a processing-only report. Output cannot be r');
        Cell('n', 'oSX', '', true, 'ipH+H+oip+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'oSW', '', true, 'ipH+H+oip+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'oSS', '', true, 'ipH+H+oip+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'oSq', '', true, 'ipH+H+oip+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'oqo', '', true, 'ipH+H+oip+H+q+H+oip+nip+.');
        Cell('n', 'oqo', 'H', false, 'ipHHoipHqH!B');
        Cell('n', 'oqU', '', true, 'ipH+H+oip+H+q+H+U+nip+.');
        Cell('n', 'oqU', 'H', false, 'ipHHoipHqH!B');
        Cell('n', 'oqX', '', true, 'ipH+H+oip+H+q+rX-nip+.');
        Cell('n', 'oqW', '', true, 'ipH+H+oip+H+q+rW-nip+.');
        Cell('n', 'oqS', '', true, 'ipH+H+oip+H+q+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'oqq', '', true, 'ipH+H+oip+H+q+H+q+nip+.');
        Cell('n', 'ooo', '', true, 'ipH+H+oip+H+oip+H+oip+nip+.');
        Cell('n', 'ooo', 'H', false, 'ipHHoipHoipH!B');
        Cell('n', 'ooU', '', true, 'ipH+H+oip+H+oip+H+U+nip+.');
        Cell('n', 'ooU', 'H', false, 'ipHHoipHoipH!B');
        Cell('n', 'ooX', '', true, 'ipH+H+oip+H+oip+rX-nip+.');
        Cell('n', 'ooW', '', true, 'ipH+H+oip+H+oip+rW-nip+.');
        Cell('n', 'ooS', '', true, 'ipH+H+oip+H+oip+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'ooq', '', true, 'ipH+H+oip+H+oip+H+q+nip+.');
        Cell('n', 'oUo', '', true, 'ipH+H+oip+H+U+H+oip+nip+.');
        Cell('n', 'oUo', 'H', false, 'ipHHoipHUH!B');
        Cell('n', 'oUU', '', true, 'ipH+H+oip+H+U+H+U+nip+.');
        Cell('n', 'oUU', 'H', false, 'ipHHoipHUH!B');
        Cell('n', 'oUX', '', true, 'ipH+H+oip+H+U+rX-nip+.');
        Cell('n', 'oUW', '', true, 'ipH+H+oip+H+U+rW-nip+.');
        Cell('n', 'oUS', '', true, 'ipH+H+oip+H+U+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'oUq', '', true, 'ipH+H+oip+H+U+H+q+nip+.');
        Cell('n', 'UXo', '', true, 'ipH+H+U+rX-!Rip+');
        Cell('n', 'UXo', 'H', false, 'ipHHUrX!R');
        Cell('n', 'UXU', '', true, 'ipH+H+U+rX-!Rip+');
        Cell('n', 'UXU', 'H', false, 'ipHHUrX!R');
        Cell('n', 'UXX', '', true, 'ipH+H+U+rX-!Rip+');
        Cell('n', 'UXW', '', true, 'ipH+H+U+rX-!Rip+');
        Cell('n', 'UXS', '', true, 'ipH+H+U+rX-!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'UXq', '', true, 'ipH+H+U+rX-H+q+nip+.');
        Cell('n', 'UWo', '', true, 'ipH+H+U+rW-!Rip+');
        Cell('n', 'UWo', 'H', false, 'ipHHUrW!R');
        Cell('n', 'UWU', '', true, 'ipH+H+U+rW-!Rip+');
        Cell('n', 'UWU', 'H', false, 'ipHHUrW!R');
        Cell('n', 'UWX', '', true, 'ipH+H+U+rW-!Rip+');
        Cell('n', 'UWW', '', true, 'ipH+H+U+rW-!Rip+');
        Cell('n', 'UWS', '', true, 'ipH+H+U+rW-!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'UWq', '', true, 'ipH+H+U+rW-H+q+nip+.');
        Cell('n', 'USo', '', true, 'ipH+H+U+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'USo', 'H', false, 'ipHHU!Report 95011 is a processing-only report. Output cannot be r');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Handed3_n_7()
    begin
        Cell('n', 'Uqo', '', true, 'ipH+H+U+H+q+H+oip+nip+.');
        Cell('n', 'Uqo', 'H', false, 'ipHHUHqH!B');
        Cell('n', 'UqU', '', true, 'ipH+H+U+H+q+H+U+nip+.');
        Cell('n', 'UqU', 'H', false, 'ipHHUHqH!B');
        Cell('n', 'UqX', '', true, 'ipH+H+U+H+q+rX-nip+.');
        Cell('n', 'UqW', '', true, 'ipH+H+U+H+q+rW-nip+.');
        Cell('n', 'UqS', '', true, 'ipH+H+U+H+q+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'Uqq', '', true, 'ipH+H+U+H+q+H+q+nip+.');
        Cell('n', 'Uoo', '', true, 'ipH+H+U+H+oip+H+oip+nip+.');
        Cell('n', 'Uoo', 'H', false, 'ipHHUHoipH!B');
        Cell('n', 'UoU', '', true, 'ipH+H+U+H+oip+H+U+nip+.');
        Cell('n', 'UoU', 'H', false, 'ipHHUHoipH!B');
        Cell('n', 'UoX', '', true, 'ipH+H+U+H+oip+rX-nip+.');
        Cell('n', 'UoW', '', true, 'ipH+H+U+H+oip+rW-nip+.');
        Cell('n', 'UoS', '', true, 'ipH+H+U+H+oip+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'Uoq', '', true, 'ipH+H+U+H+oip+H+q+nip+.');
        Cell('n', 'UUo', '', true, 'ipH+H+U+H+U+H+oip+nip+.');
        Cell('n', 'UUo', 'H', false, 'ipHHUHUH!B');
        Cell('n', 'UUU', '', true, 'ipH+H+U+H+U+H+U+nip+.');
        Cell('n', 'UUU', 'H', false, 'ipHHUHUH!B');
        Cell('n', 'UUX', '', true, 'ipH+H+U+H+U+rX-nip+.');
        Cell('n', 'UUW', '', true, 'ipH+H+U+H+U+rW-nip+.');
        Cell('n', 'UUS', '', true, 'ipH+H+U+H+U+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'UUq', '', true, 'ipH+H+U+H+U+H+q+nip+.');
        Cell('n', 'X1o', '', true, 'ipH+rX-1+H+oip+nip+.');
        Cell('n', 'X1o', 'H', false, 'ipHrX1H!B');
        Cell('n', 'X1U', '', true, 'ipH+rX-1+H+U+nip+.');
        Cell('n', 'X1U', 'H', false, 'ipHrX1H!B');
        Cell('n', 'X1X', '', true, 'ipH+rX-1+!Rip+');
        Cell('n', 'X1W', '', true, 'ipH+rX-1+!Rip+');
        Cell('n', 'X1S', '', true, 'ipH+rX-1+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'X1q', '', true, 'ipH+rX-1+H+q+nip+.');
        Cell('n', 'X0o', '', true, 'ipH+rX-0-!Rip+');
        Cell('n', 'X0o', 'H', false, 'ipHrX0!R');
        Cell('n', 'X0U', '', true, 'ipH+rX-0-!Rip+');
        Cell('n', 'X0U', 'H', false, 'ipHrX0!R');
        Cell('n', 'X0X', '', true, 'ipH+rX-0-!Rip+');
        Cell('n', 'X0W', '', true, 'ipH+rX-0-!Rip+');
        Cell('n', 'X0S', '', true, 'ipH+rX-0-!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'X0q', '', true, 'ipH+rX-0-H+q+nip+.');
        Cell('n', 'W1o', '', true, 'ipH+rW-1+H+oip+nip+.');
        Cell('n', 'W1o', 'H', false, 'ipHrW1H!B');
        Cell('n', 'W1U', '', true, 'ipH+rW-1+H+U+nip+.');
        Cell('n', 'W1U', 'H', false, 'ipHrW1H!B');
        Cell('n', 'W1X', '', true, 'ipH+rW-1+!Rip+');
        Cell('n', 'W1W', '', true, 'ipH+rW-1+!Rip+');
        Cell('n', 'W1S', '', true, 'ipH+rW-1+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'W1q', '', true, 'ipH+rW-1+H+q+nip+.');
        Cell('n', 'W0o', '', true, 'ipH+rW-0-!Rip+');
        Cell('n', 'W0o', 'H', false, 'ipHrW0!R');
        Cell('n', 'W0U', '', true, 'ipH+rW-0-!Rip+');
        Cell('n', 'W0U', 'H', false, 'ipHrW0!R');
        Cell('n', 'W0X', '', true, 'ipH+rW-0-!Rip+');
        Cell('n', 'W0W', '', true, 'ipH+rW-0-!Rip+');
        Cell('n', 'W0S', '', true, 'ipH+rW-0-!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'W0q', '', true, 'ipH+rW-0-H+q+nip+.');
        Cell('n', 'S1o', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'S1o', 'H', false, 'ipH!Report 95011 is a processing-only report. Output cannot be r');
        Cell('n', 'S1U', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'S1U', 'H', false, 'ipH!Report 95011 is a processing-only report. Output cannot be r');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Handed3_n_8()
    begin
        Cell('n', 'S1X', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'S1W', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'S1S', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'S1q', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'S0o', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'S0o', 'H', false, 'ipH!Report 95011 is a processing-only report. Output cannot be r');
        Cell('n', 'S0U', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'S0U', 'H', false, 'ipH!Report 95011 is a processing-only report. Output cannot be r');
        Cell('n', 'S0X', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'S0W', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'S0S', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'S0q', '', true, 'ipH+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'q1o', '', true, 'ipH+H+q+1+H+oip+nip+.');
        Cell('n', 'q1o', 'H', false, 'ipHHq1H!B');
        Cell('n', 'q1U', '', true, 'ipH+H+q+1+H+U+nip+.');
        Cell('n', 'q1U', 'H', false, 'ipHHq1H!B');
        Cell('n', 'q1X', '', true, 'ipH+H+q+1+rX-nip+.');
        Cell('n', 'q1W', '', true, 'ipH+H+q+1+rW-nip+.');
        Cell('n', 'q1S', '', true, 'ipH+H+q+1+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'q1q', '', true, 'ipH+H+q+1+H+q+nip+.');
        Cell('n', 'q0o', '', true, 'ipH+H+q+0-roip+nip+.');
        Cell('n', 'q0o', 'H', false, 'ipHHq0ron.');
        Cell('n', 'q0U', '', true, 'ipH+H+q+0-rU-nip+.');
        Cell('n', 'q0U', 'H', false, 'ipHHq0rUn.');
        Cell('n', 'q0X', '', true, 'ipH+H+q+0-rX-nip+.');
        Cell('n', 'q0W', '', true, 'ipH+H+q+0-rW-nip+.');
        Cell('n', 'q0S', '', true, 'ipH+H+q+0-!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'q0q', '', true, 'ipH+H+q+0-H+q+nip+.');
        Cell('n', 'o1o', '', true, 'ipH+H+oip+1+H+oip+nip+.');
        Cell('n', 'o1o', 'H', false, 'ipHHoip1H!B');
        Cell('n', 'o1U', '', true, 'ipH+H+oip+1+H+U+nip+.');
        Cell('n', 'o1U', 'H', false, 'ipHHoip1H!B');
        Cell('n', 'o1X', '', true, 'ipH+H+oip+1+rX-nip+.');
        Cell('n', 'o1W', '', true, 'ipH+H+oip+1+rW-nip+.');
        Cell('n', 'o1S', '', true, 'ipH+H+oip+1+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'o1q', '', true, 'ipH+H+oip+1+H+q+nip+.');
        Cell('n', 'o0o', '', true, 'ipH+H+oip+0-roip+nip+.');
        Cell('n', 'o0o', 'H', false, 'ipHHoip0ron.');
        Cell('n', 'o0U', '', true, 'ipH+H+oip+0-rU-nip+.');
        Cell('n', 'o0U', 'H', false, 'ipHHoip0rUn.');
        Cell('n', 'o0X', '', true, 'ipH+H+oip+0-rX-nip+.');
        Cell('n', 'o0W', '', true, 'ipH+H+oip+0-rW-nip+.');
        Cell('n', 'o0S', '', true, 'ipH+H+oip+0-!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'o0q', '', true, 'ipH+H+oip+0-H+q+nip+.');
        Cell('n', 'U1o', '', true, 'ipH+H+U+1+H+oip+nip+.');
        Cell('n', 'U1o', 'H', false, 'ipHHU1H!B');
        Cell('n', 'U1U', '', true, 'ipH+H+U+1+H+U+nip+.');
        Cell('n', 'U1U', 'H', false, 'ipHHU1H!B');
        Cell('n', 'U1X', '', true, 'ipH+H+U+1+rX-nip+.');
        Cell('n', 'U1W', '', true, 'ipH+H+U+1+rW-nip+.');
        Cell('n', 'U1S', '', true, 'ipH+H+U+1+!Report 95011 is a processing-only report. Output cannot be rip+');
        Cell('n', 'U1q', '', true, 'ipH+H+U+1+H+q+nip+.');
        Cell('n', 'U0o', '', true, 'ipH+H+U+0-roip+nip+.');
        Cell('n', 'U0o', 'H', false, 'ipHHU0ron.');
        Cell('n', 'U0U', '', true, 'ipH+H+U+0-rU-nip+.');
        Cell('n', 'U0U', 'H', false, 'ipHHU0rUn.');
        Cell('n', 'U0X', '', true, 'ipH+H+U+0-rX-nip+.');
        Cell('n', 'U0W', '', true, 'ipH+H+U+0-rW-nip+.');
        Check();
    end;

    local procedure Cell(TestPlan: Text; HandlerPlan: Text; Arm: Text; Getter: Boolean; Expected: Text)
    var
        V: Report "RST Proc";
        Row: Record "RST Row";
        Target: Record "RST Target" temporary;
        OutStr: OutStream;
        Step: Text[1];
        I: Integer;
        Got: Text;
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        Target.Data.CreateOutStream(OutStr);
        Log.Set(HandlerPlan, Arm, Getter);
        I := 1;
        repeat
            asserterror
            begin
                while I <= StrLen(TestPlan) do begin
                    Step := CopyStr(TestPlan, I, 1);
                    I += 1;
                    if I > StrLen(TestPlan) then
                        Log.LastStep('T');
                    case Step of
                        '1': V.UseRequestPage(true);
                        '0': V.UseRequestPage(false);
                        'X': V.Execute('');
                        'W': V.Print('');
                        'S': V.SaveAs('', ReportFormat::Xml, OutStr);
                        's': Log.Flag(V.SaveAs('', ReportFormat::Xml, OutStr));
                        'q': Log.Add(V.RunRequestPage());
                        'o': V.Run();
                        'U': V.RunModal();
                        'C': Clear(V);
                        'n': Report.RunModal(Report::"RST Proc");
                        'f': Report.RunModal(Report::"RST Proc", false, false);
                        't': Report.RunModal(Report::"RST Proc", true, false);
                        'r': Report.Run(Report::"RST Proc");
                        'g': Report.Run(Report::"RST Proc", false, false);
                        'Q': Log.Add(Report.RunRequestPage(Report::"RST Proc"));
                    end;
                    Log.Add(Step);
                    if Log.Getter() then
                        Log.Flag(V.UseRequestPage());
                end;
                Error('end');
            end;
            Log.Ended();
            if Getter and (GetLastErrorText() <> 'end') then
                Log.Flag(V.UseRequestPage());
        until I > StrLen(TestPlan);
        Got := Log.Take();
        if Got = Expected then
            Every.Append('|=')
        else begin
            Every.Append('|' + Got);
            Bad := true;
        end;
    end;

    local procedure Check()
    var
        Cells: Text;
        Failed: Boolean;
    begin
        Log.SetQuiet();
        Report.RunModal(Report::"RST Proc");
        Cells := Every.ToText();
        Failed := Bad;
        Every.Clear();
        Bad := false;
        if Failed then
            Error('%1', 'cells ' + Cells);
    end;

    [ReportHandler]
    procedure Handler(var Rep: Report "RST Proc")
    var
        Mine: Report "RST Proc";
        Row: Record "RST Row";
        Target: Record "RST Target" temporary;
        OutStr: OutStream;
        Plan: Text;
        Step: Text[1];
        I: Integer;
        N: Integer;
        OnMine: Boolean;
    begin
        if Log.Quiet() then
            exit;
        N := Log.NextCall();
        Log.Add('H');
        if Log.Getter() then
            Log.Flag(Rep.UseRequestPage());
        Plan := Log.GetPlan();
        if (N > 1) or (Plan = '') then begin
            if Log.Armed() then begin
                Row.Id := 100 + N;
                Row.Insert();
                Log.Add('w');
            end;
            exit;
        end;
        Target.Data.CreateOutStream(OutStr);
        for I := 1 to StrLen(Plan) do begin
            Step := CopyStr(Plan, I, 1);
            if I = StrLen(Plan) then
                Log.LastStep('H');
            if Step = '>' then
                OnMine := true
            else
                if OnMine then begin
                    case Step of
                        '1': Mine.UseRequestPage(true);
                        '0': Mine.UseRequestPage(false);
                        'X': Mine.Execute('');
                        'W': Mine.Print('');
                        'S': Mine.SaveAs('', ReportFormat::Xml, OutStr);
                        's': Log.Flag(Mine.SaveAs('', ReportFormat::Xml, OutStr));
                        'q': Log.Add(Mine.RunRequestPage());
                        'o': Mine.Run();
                        'U': Mine.RunModal();
                        'C': Clear(Mine);
                        'n': Report.RunModal(Report::"RST Proc");
                        'f': Report.RunModal(Report::"RST Proc", false, false);
                        't': Report.RunModal(Report::"RST Proc", true, false);
                        'r': Report.Run(Report::"RST Proc");
                        'g': Report.Run(Report::"RST Proc", false, false);
                        'Q': Log.Add(Report.RunRequestPage(Report::"RST Proc"));
                    end;
                    Log.Add(Step);
                    if Log.Getter() then
                        Log.Flag(Mine.UseRequestPage());
                end else begin
                    case Step of
                        '1': Rep.UseRequestPage(true);
                        '0': Rep.UseRequestPage(false);
                        'X': Rep.Execute('');
                        'W': Rep.Print('');
                        'S': Rep.SaveAs('', ReportFormat::Xml, OutStr);
                        's': Log.Flag(Rep.SaveAs('', ReportFormat::Xml, OutStr));
                        'q': Log.Add(Rep.RunRequestPage());
                        'o': Rep.Run();
                        'U': Rep.RunModal();
                        'C': Clear(Rep);
                        'n': Report.RunModal(Report::"RST Proc");
                        'f': Report.RunModal(Report::"RST Proc", false, false);
                        't': Report.RunModal(Report::"RST Proc", true, false);
                        'r': Report.Run(Report::"RST Proc");
                        'g': Report.Run(Report::"RST Proc", false, false);
                        'Q': Log.Add(Report.RunRequestPage(Report::"RST Proc"));
                    end;
                    Log.Add(Step);
                    if Log.Getter() then
                        Log.Flag(Rep.UseRequestPage());
                end;
        end;
    end;

    var
        Log: Codeunit "RST Log";
        Every: TextBuilder;
        Bad: Boolean;
}

codeunit 95022 "RST Off Tests"
{
    Subtype = Test;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Test_1()
    begin
        Cell('o', '', 'T', false, 'ipHwo.');
        Cell('o', '', '', true, 'ipH-oip-.');
        Cell('U', '', 'T', false, 'ipHwU.');
        Cell('U', '', '', true, 'ipH-U-.');
        Cell('X', '', 'T', false, 'ipHwX.');
        Cell('X', '', '', true, 'ipH-X-.');
        Cell('W', '', 'T', false, 'ipHwW.');
        Cell('W', '', '', true, 'ipH-W-.');
        Cell('S', '', 'T', false, 'iprS.');
        Cell('S', '', '', true, 'iprS-.');
        Cell('s', '', 'T', false, 'ipr+s.');
        Cell('s', '', '', true, 'ipr+s-.');
        Cell('q', '', 'T', false, 'ipH!B');
        Cell('q', '', '', true, 'ipH+q+.');
        Cell('1o', '', 'T', false, 'ip1H!B');
        Cell('1o', '', '', true, 'ip1+H+oip-.');
        Cell('1U', '', 'T', false, 'ip1H!B');
        Cell('1U', '', '', true, 'ip1+H+U+.');
        Cell('1X', '', 'T', false, 'ip1HwX.');
        Cell('1X', '', '', true, 'ip1+H-X-.');
        Cell('1W', '', 'T', false, 'ip1HwW.');
        Cell('1W', '', '', true, 'ip1+H-W-.');
        Cell('1S', '', 'T', false, 'ip1rS.');
        Cell('1S', '', '', true, 'ip1+rS+.');
        Cell('1s', '', 'T', false, 'ip1r+s.');
        Cell('1s', '', '', true, 'ip1+r+s+.');
        Cell('1q', '', 'T', false, 'ip1H!B');
        Cell('1q', '', '', true, 'ip1+H+q+.');
        Cell('0o', '', 'T', false, 'ip0Hwo.');
        Cell('0o', '', '', true, 'ip0-H-oip-.');
        Cell('0U', '', 'T', false, 'ip0HwU.');
        Cell('0U', '', '', true, 'ip0-H-U-.');
        Cell('0X', '', 'T', false, 'ip0HwX.');
        Cell('0X', '', '', true, 'ip0-H-X-.');
        Cell('0W', '', 'T', false, 'ip0HwW.');
        Cell('0W', '', '', true, 'ip0-H-W-.');
        Cell('0S', '', 'T', false, 'ip0rS.');
        Cell('0S', '', '', true, 'ip0-rS-.');
        Cell('0s', '', 'T', false, 'ip0r+s.');
        Cell('0s', '', '', true, 'ip0-r+s-.');
        Cell('0q', '', 'T', false, 'ip0H!B');
        Cell('0q', '', '', true, 'ip0-H+q+.');
        Cell('Xo', '', 'T', false, 'ipHXHwo.');
        Cell('Xo', '', '', true, 'ipH-X-H-oip-.');
        Cell('XU', '', 'T', false, 'ipHXHwU.');
        Cell('XU', '', '', true, 'ipH-X-H-U-.');
        Cell('XX', '', 'T', false, 'ipHXHwX.');
        Cell('XX', '', '', true, 'ipH-X-H-X-.');
        Cell('XW', '', 'T', false, 'ipHXHwW.');
        Cell('XW', '', '', true, 'ipH-X-H-W-.');
        Cell('XS', '', 'T', false, 'ipHXrS.');
        Cell('XS', '', '', true, 'ipH-X-rS-.');
        Cell('Xs', '', 'T', false, 'ipHXr+s.');
        Cell('Xs', '', '', true, 'ipH-X-r+s-.');
        Cell('Xq', '', 'T', false, 'ipHXH!B');
        Cell('Xq', '', '', true, 'ipH-X-H+q+.');
        Cell('Wo', '', 'T', false, 'ipHWHwo.');
        Cell('Wo', '', '', true, 'ipH-W-H-oip-.');
        Cell('WU', '', 'T', false, 'ipHWHwU.');
        Cell('WU', '', '', true, 'ipH-W-H-U-.');
        Cell('WX', '', 'T', false, 'ipHWHwX.');
        Cell('WX', '', '', true, 'ipH-W-H-X-.');
        Cell('WW', '', 'T', false, 'ipHWHwW.');
        Cell('WW', '', '', true, 'ipH-W-H-W-.');
        Cell('WS', '', 'T', false, 'ipHWrS.');
        Cell('WS', '', '', true, 'ipH-W-rS-.');
        Cell('Ws', '', 'T', false, 'ipHWr+s.');
        Cell('Ws', '', '', true, 'ipH-W-r+s-.');
        Cell('Wq', '', 'T', false, 'ipHWH!B');
        Cell('Wq', '', '', true, 'ipH-W-H+q+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Test_2()
    begin
        Cell('So', '', 'T', false, 'iprSHwo.');
        Cell('So', '', '', true, 'iprS-H-oip-.');
        Cell('SU', '', 'T', false, 'iprSHwU.');
        Cell('SU', '', '', true, 'iprS-H-U-.');
        Cell('SX', '', 'T', false, 'iprSHwX.');
        Cell('SX', '', '', true, 'iprS-H-X-.');
        Cell('SW', '', 'T', false, 'iprSHwW.');
        Cell('SW', '', '', true, 'iprS-H-W-.');
        Cell('SS', '', 'T', false, 'iprS!R');
        Cell('SS', '', '', true, 'iprS-!R-');
        Cell('Ss', '', 'T', false, 'iprS-s.');
        Cell('Ss', '', '', true, 'iprS--s-.');
        Cell('Sq', '', 'T', false, 'iprSH!B');
        Cell('Sq', '', '', true, 'iprS-H+q+.');
        Cell('qo', '', 'T', false, 'ipHqH!B');
        Cell('qo', '', '', true, 'ipH+q+H+oip-.');
        Cell('qU', '', 'T', false, 'ipHqH!B');
        Cell('qU', '', '', true, 'ipH+q+H+U+.');
        Cell('qX', '', 'T', false, 'ipHqHwX.');
        Cell('qX', '', '', true, 'ipH+q+H-X-.');
        Cell('qW', '', 'T', false, 'ipHqHwW.');
        Cell('qW', '', '', true, 'ipH+q+H-W-.');
        Cell('qS', '', 'T', false, 'ipHqrS.');
        Cell('qS', '', '', true, 'ipH+q+rS+.');
        Cell('qs', '', 'T', false, 'ipHqr+s.');
        Cell('qs', '', '', true, 'ipH+q+r+s+.');
        Cell('qq', '', 'T', false, 'ipHqH!B');
        Cell('qq', '', '', true, 'ipH+q+H+q+.');
        Cell('oo', '', 'T', false, 'ipHoipHwo.');
        Cell('oo', '', '', true, 'ipH-oip-H-oip-.');
        Cell('oU', '', 'T', false, 'ipHoipHwU.');
        Cell('oU', '', '', true, 'ipH-oip-H-U-.');
        Cell('oX', '', 'T', false, 'ipHoipHwX.');
        Cell('oX', '', '', true, 'ipH-oip-H-X-.');
        Cell('oW', '', 'T', false, 'ipHoipHwW.');
        Cell('oW', '', '', true, 'ipH-oip-H-W-.');
        Cell('oS', '', 'T', false, 'ipHoiprS.');
        Cell('oS', '', '', true, 'ipH-oip-rS-.');
        Cell('os', '', 'T', false, 'ipHoipr+s.');
        Cell('os', '', '', true, 'ipH-oip-r+s-.');
        Cell('oq', '', 'T', false, 'ipHoipH!B');
        Cell('oq', '', '', true, 'ipH-oip-H+q+.');
        Cell('Uo', '', 'T', false, 'ipHUHwo.');
        Cell('Uo', '', '', true, 'ipH-U-H-oip-.');
        Cell('UU', '', 'T', false, 'ipHUHwU.');
        Cell('UU', '', '', true, 'ipH-U-H-U-.');
        Cell('UX', '', 'T', false, 'ipHUHwX.');
        Cell('UX', '', '', true, 'ipH-U-H-X-.');
        Cell('UW', '', 'T', false, 'ipHUHwW.');
        Cell('UW', '', '', true, 'ipH-U-H-W-.');
        Cell('US', '', 'T', false, 'ipHUrS.');
        Cell('US', '', '', true, 'ipH-U-rS-.');
        Cell('Us', '', 'T', false, 'ipHUr+s.');
        Cell('Us', '', '', true, 'ipH-U-r+s-.');
        Cell('Uq', '', 'T', false, 'ipHUH!B');
        Cell('Uq', '', '', true, 'ipH-U-H+q+.');
        Cell('Co', '', 'T', false, 'CipHwo.');
        Cell('Co', '', '', true, 'Cip-H-oip-.');
        Cell('CU', '', 'T', false, 'CipHwU.');
        Cell('CU', '', '', true, 'Cip-H-U-.');
        Cell('CX', '', 'T', false, 'CipHwX.');
        Cell('CX', '', '', true, 'Cip-H-X-.');
        Cell('CW', '', 'T', false, 'CipHwW.');
        Cell('CW', '', '', true, 'Cip-H-W-.');
        Cell('CS', '', 'T', false, 'CiprS.');
        Cell('CS', '', '', true, 'Cip-rS-.');
        Cell('Cs', '', 'T', false, 'Cipr+s.');
        Cell('Cs', '', '', true, 'Cip-r+s-.');
        Cell('Cq', '', 'T', false, 'CipH!B');
        Cell('Cq', '', '', true, 'Cip-H+q+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Handed_n_1()
    begin
        Cell('n', 'o', 'H', false, 'ipHHwon.');
        Cell('n', 'o', '', true, 'ipH-H-oip-nip-.');
        Cell('n', 'U', 'H', false, 'ipHHwUn.');
        Cell('n', 'U', '', true, 'ipH-H-U-nip-.');
        Cell('n', 'X', 'H', false, 'ipHHwXn.');
        Cell('n', 'X', '', true, 'ipH-H-X-nip-.');
        Cell('n', 'W', 'H', false, 'ipHHwWn.');
        Cell('n', 'W', '', true, 'ipH-H-W-nip-.');
        Cell('n', 'S', 'H', false, 'ipHrSn.');
        Cell('n', 'S', '', true, 'ipH-rS-nip-.');
        Cell('n', 's', 'H', false, 'ipHr+sn.');
        Cell('n', 's', '', true, 'ipH-r+s-nip-.');
        Cell('n', 'q', 'H', false, 'ipHH!B');
        Cell('n', 'q', '', true, 'ipH-H+q+nip-.');
        Cell('n', '1o', 'H', false, 'ipH1H!B');
        Cell('n', '1o', '', true, 'ipH-1+H+oip-nip-.');
        Cell('n', '1U', 'H', false, 'ipH1H!B');
        Cell('n', '1U', '', true, 'ipH-1+H+U+nip-.');
        Cell('n', '1X', 'H', false, 'ipH1HwXn.');
        Cell('n', '1X', '', true, 'ipH-1+H-X-nip-.');
        Cell('n', '1W', 'H', false, 'ipH1HwWn.');
        Cell('n', '1W', '', true, 'ipH-1+H-W-nip-.');
        Cell('n', '1S', 'H', false, 'ipH1rSn.');
        Cell('n', '1S', '', true, 'ipH-1+rS+nip-.');
        Cell('n', '1s', 'H', false, 'ipH1r+sn.');
        Cell('n', '1s', '', true, 'ipH-1+r+s+nip-.');
        Cell('n', '1q', 'H', false, 'ipH1H!B');
        Cell('n', '1q', '', true, 'ipH-1+H+q+nip-.');
        Cell('n', '0o', 'H', false, 'ipH0Hwon.');
        Cell('n', '0o', '', true, 'ipH-0-H-oip-nip-.');
        Cell('n', '0U', 'H', false, 'ipH0HwUn.');
        Cell('n', '0U', '', true, 'ipH-0-H-U-nip-.');
        Cell('n', '0X', 'H', false, 'ipH0HwXn.');
        Cell('n', '0X', '', true, 'ipH-0-H-X-nip-.');
        Cell('n', '0W', 'H', false, 'ipH0HwWn.');
        Cell('n', '0W', '', true, 'ipH-0-H-W-nip-.');
        Cell('n', '0S', 'H', false, 'ipH0rSn.');
        Cell('n', '0S', '', true, 'ipH-0-rS-nip-.');
        Cell('n', '0s', 'H', false, 'ipH0r+sn.');
        Cell('n', '0s', '', true, 'ipH-0-r+s-nip-.');
        Cell('n', '0q', 'H', false, 'ipH0H!B');
        Cell('n', '0q', '', true, 'ipH-0-H+q+nip-.');
        Cell('n', 'Xo', 'H', false, 'ipHHXHwon.');
        Cell('n', 'Xo', '', true, 'ipH-H-X-H-oip-nip-.');
        Cell('n', 'XU', 'H', false, 'ipHHXHwUn.');
        Cell('n', 'XU', '', true, 'ipH-H-X-H-U-nip-.');
        Cell('n', 'XX', 'H', false, 'ipHHXHwXn.');
        Cell('n', 'XX', '', true, 'ipH-H-X-H-X-nip-.');
        Cell('n', 'XW', 'H', false, 'ipHHXHwWn.');
        Cell('n', 'XW', '', true, 'ipH-H-X-H-W-nip-.');
        Cell('n', 'XS', 'H', false, 'ipHHXrSn.');
        Cell('n', 'XS', '', true, 'ipH-H-X-rS-nip-.');
        Cell('n', 'Xs', 'H', false, 'ipHHXr+sn.');
        Cell('n', 'Xs', '', true, 'ipH-H-X-r+s-nip-.');
        Cell('n', 'Xq', 'H', false, 'ipHHXH!B');
        Cell('n', 'Xq', '', true, 'ipH-H-X-H+q+nip-.');
        Cell('n', 'Wo', 'H', false, 'ipHHWHwon.');
        Cell('n', 'Wo', '', true, 'ipH-H-W-H-oip-nip-.');
        Cell('n', 'WU', 'H', false, 'ipHHWHwUn.');
        Cell('n', 'WU', '', true, 'ipH-H-W-H-U-nip-.');
        Cell('n', 'WX', 'H', false, 'ipHHWHwXn.');
        Cell('n', 'WX', '', true, 'ipH-H-W-H-X-nip-.');
        Cell('n', 'WW', 'H', false, 'ipHHWHwWn.');
        Cell('n', 'WW', '', true, 'ipH-H-W-H-W-nip-.');
        Cell('n', 'WS', 'H', false, 'ipHHWrSn.');
        Cell('n', 'WS', '', true, 'ipH-H-W-rS-nip-.');
        Cell('n', 'Ws', 'H', false, 'ipHHWr+sn.');
        Cell('n', 'Ws', '', true, 'ipH-H-W-r+s-nip-.');
        Cell('n', 'Wq', 'H', false, 'ipHHWH!B');
        Cell('n', 'Wq', '', true, 'ipH-H-W-H+q+nip-.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Handed_n_2()
    begin
        Cell('n', 'So', 'H', false, 'ipHrSHwon.');
        Cell('n', 'So', '', true, 'ipH-rS-H-oip-nip-.');
        Cell('n', 'SU', 'H', false, 'ipHrSHwUn.');
        Cell('n', 'SU', '', true, 'ipH-rS-H-U-nip-.');
        Cell('n', 'SX', 'H', false, 'ipHrSHwXn.');
        Cell('n', 'SX', '', true, 'ipH-rS-H-X-nip-.');
        Cell('n', 'SW', 'H', false, 'ipHrSHwWn.');
        Cell('n', 'SW', '', true, 'ipH-rS-H-W-nip-.');
        Cell('n', 'SS', 'H', false, 'ipHrS!R');
        Cell('n', 'SS', '', true, 'ipH-rS-!Rip-');
        Cell('n', 'Ss', 'H', false, 'ipHrS-sn.');
        Cell('n', 'Ss', '', true, 'ipH-rS--s-nip-.');
        Cell('n', 'Sq', 'H', false, 'ipHrSH!B');
        Cell('n', 'Sq', '', true, 'ipH-rS-H+q+nip-.');
        Cell('n', 'qo', 'H', false, 'ipHHqH!B');
        Cell('n', 'qo', '', true, 'ipH-H+q+H+oip-nip-.');
        Cell('n', 'qU', 'H', false, 'ipHHqH!B');
        Cell('n', 'qU', '', true, 'ipH-H+q+H+U+nip-.');
        Cell('n', 'qX', 'H', false, 'ipHHqHwXn.');
        Cell('n', 'qX', '', true, 'ipH-H+q+H-X-nip-.');
        Cell('n', 'qW', 'H', false, 'ipHHqHwWn.');
        Cell('n', 'qW', '', true, 'ipH-H+q+H-W-nip-.');
        Cell('n', 'qS', 'H', false, 'ipHHqrSn.');
        Cell('n', 'qS', '', true, 'ipH-H+q+rS+nip-.');
        Cell('n', 'qs', 'H', false, 'ipHHqr+sn.');
        Cell('n', 'qs', '', true, 'ipH-H+q+r+s+nip-.');
        Cell('n', 'qq', 'H', false, 'ipHHqH!B');
        Cell('n', 'qq', '', true, 'ipH-H+q+H+q+nip-.');
        Cell('n', 'oo', 'H', false, 'ipHHoipHwon.');
        Cell('n', 'oo', '', true, 'ipH-H-oip-H-oip-nip-.');
        Cell('n', 'oU', 'H', false, 'ipHHoipHwUn.');
        Cell('n', 'oU', '', true, 'ipH-H-oip-H-U-nip-.');
        Cell('n', 'oX', 'H', false, 'ipHHoipHwXn.');
        Cell('n', 'oX', '', true, 'ipH-H-oip-H-X-nip-.');
        Cell('n', 'oW', 'H', false, 'ipHHoipHwWn.');
        Cell('n', 'oW', '', true, 'ipH-H-oip-H-W-nip-.');
        Cell('n', 'oS', 'H', false, 'ipHHoiprSn.');
        Cell('n', 'oS', '', true, 'ipH-H-oip-rS-nip-.');
        Cell('n', 'os', 'H', false, 'ipHHoipr+sn.');
        Cell('n', 'os', '', true, 'ipH-H-oip-r+s-nip-.');
        Cell('n', 'oq', 'H', false, 'ipHHoipH!B');
        Cell('n', 'oq', '', true, 'ipH-H-oip-H+q+nip-.');
        Cell('n', 'Uo', 'H', false, 'ipHHUHwon.');
        Cell('n', 'Uo', '', true, 'ipH-H-U-H-oip-nip-.');
        Cell('n', 'UU', 'H', false, 'ipHHUHwUn.');
        Cell('n', 'UU', '', true, 'ipH-H-U-H-U-nip-.');
        Cell('n', 'UX', 'H', false, 'ipHHUHwXn.');
        Cell('n', 'UX', '', true, 'ipH-H-U-H-X-nip-.');
        Cell('n', 'UW', 'H', false, 'ipHHUHwWn.');
        Cell('n', 'UW', '', true, 'ipH-H-U-H-W-nip-.');
        Cell('n', 'US', 'H', false, 'ipHHUrSn.');
        Cell('n', 'US', '', true, 'ipH-H-U-rS-nip-.');
        Cell('n', 'Us', 'H', false, 'ipHHUr+sn.');
        Cell('n', 'Us', '', true, 'ipH-H-U-r+s-nip-.');
        Cell('n', 'Uq', 'H', false, 'ipHHUH!B');
        Cell('n', 'Uq', '', true, 'ipH-H-U-H+q+nip-.');
        Cell('n', 'Co', 'H', false, 'ipHCipHwon.');
        Cell('n', 'Co', '', true, 'ipH-Cip-H-oip-nip-.');
        Cell('n', 'CU', 'H', false, 'ipHCipHwUn.');
        Cell('n', 'CU', '', true, 'ipH-Cip-H-U-nip-.');
        Cell('n', 'CX', 'H', false, 'ipHCipHwXn.');
        Cell('n', 'CX', '', true, 'ipH-Cip-H-X-nip-.');
        Cell('n', 'CW', 'H', false, 'ipHCipHwWn.');
        Cell('n', 'CW', '', true, 'ipH-Cip-H-W-nip-.');
        Cell('n', 'CS', 'H', false, 'ipHCiprSn.');
        Cell('n', 'CS', '', true, 'ipH-Cip-rS-nip-.');
        Cell('n', 'Cs', 'H', false, 'ipHCipr+sn.');
        Cell('n', 'Cs', '', true, 'ipH-Cip-r+s-nip-.');
        Cell('n', 'Cq', 'H', false, 'ipHCipH!B');
        Cell('n', 'Cq', '', true, 'ipH-Cip-H+q+nip-.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Second_n_1()
    begin
        Cell('n', '>o', 'H', false, 'ipHipHwon.');
        Cell('n', '>o', '', true, 'ipH-ipH-oip-nip-.');
        Cell('n', '>U', 'H', false, 'ipHipHwUn.');
        Cell('n', '>U', '', true, 'ipH-ipH-U-nip-.');
        Cell('n', '>X', 'H', false, 'ipHipHwXn.');
        Cell('n', '>X', '', true, 'ipH-ipH-X-nip-.');
        Cell('n', '>W', 'H', false, 'ipHipHwWn.');
        Cell('n', '>W', '', true, 'ipH-ipH-W-nip-.');
        Cell('n', '>S', 'H', false, 'ipHiprSn.');
        Cell('n', '>S', '', true, 'ipH-iprS-nip-.');
        Cell('n', '>s', 'H', false, 'ipHipr+sn.');
        Cell('n', '>s', '', true, 'ipH-ipr+s-nip-.');
        Cell('n', '>q', 'H', false, 'ipHipH!B');
        Cell('n', '>q', '', true, 'ipH-ipH+q+nip-.');
        Cell('n', '>1o', 'H', false, 'ipHip1H!B');
        Cell('n', '>1o', '', true, 'ipH-ip1+H+oip-nip-.');
        Cell('n', '>1U', 'H', false, 'ipHip1H!B');
        Cell('n', '>1U', '', true, 'ipH-ip1+H+U+nip-.');
        Cell('n', '>1X', 'H', false, 'ipHip1HwXn.');
        Cell('n', '>1X', '', true, 'ipH-ip1+H-X-nip-.');
        Cell('n', '>1W', 'H', false, 'ipHip1HwWn.');
        Cell('n', '>1W', '', true, 'ipH-ip1+H-W-nip-.');
        Cell('n', '>1S', 'H', false, 'ipHip1rSn.');
        Cell('n', '>1S', '', true, 'ipH-ip1+rS+nip-.');
        Cell('n', '>1s', 'H', false, 'ipHip1r+sn.');
        Cell('n', '>1s', '', true, 'ipH-ip1+r+s+nip-.');
        Cell('n', '>1q', 'H', false, 'ipHip1H!B');
        Cell('n', '>1q', '', true, 'ipH-ip1+H+q+nip-.');
        Cell('n', '>0o', 'H', false, 'ipHip0Hwon.');
        Cell('n', '>0o', '', true, 'ipH-ip0-H-oip-nip-.');
        Cell('n', '>0U', 'H', false, 'ipHip0HwUn.');
        Cell('n', '>0U', '', true, 'ipH-ip0-H-U-nip-.');
        Cell('n', '>0X', 'H', false, 'ipHip0HwXn.');
        Cell('n', '>0X', '', true, 'ipH-ip0-H-X-nip-.');
        Cell('n', '>0W', 'H', false, 'ipHip0HwWn.');
        Cell('n', '>0W', '', true, 'ipH-ip0-H-W-nip-.');
        Cell('n', '>0S', 'H', false, 'ipHip0rSn.');
        Cell('n', '>0S', '', true, 'ipH-ip0-rS-nip-.');
        Cell('n', '>0s', 'H', false, 'ipHip0r+sn.');
        Cell('n', '>0s', '', true, 'ipH-ip0-r+s-nip-.');
        Cell('n', '>0q', 'H', false, 'ipHip0H!B');
        Cell('n', '>0q', '', true, 'ipH-ip0-H+q+nip-.');
        Cell('n', '>Xo', 'H', false, 'ipHipHXHwon.');
        Cell('n', '>Xo', '', true, 'ipH-ipH-X-H-oip-nip-.');
        Cell('n', '>XU', 'H', false, 'ipHipHXHwUn.');
        Cell('n', '>XU', '', true, 'ipH-ipH-X-H-U-nip-.');
        Cell('n', '>XX', 'H', false, 'ipHipHXHwXn.');
        Cell('n', '>XX', '', true, 'ipH-ipH-X-H-X-nip-.');
        Cell('n', '>XW', 'H', false, 'ipHipHXHwWn.');
        Cell('n', '>XW', '', true, 'ipH-ipH-X-H-W-nip-.');
        Cell('n', '>XS', 'H', false, 'ipHipHXrSn.');
        Cell('n', '>XS', '', true, 'ipH-ipH-X-rS-nip-.');
        Cell('n', '>Xs', 'H', false, 'ipHipHXr+sn.');
        Cell('n', '>Xs', '', true, 'ipH-ipH-X-r+s-nip-.');
        Cell('n', '>Xq', 'H', false, 'ipHipHXH!B');
        Cell('n', '>Xq', '', true, 'ipH-ipH-X-H+q+nip-.');
        Cell('n', '>Wo', 'H', false, 'ipHipHWHwon.');
        Cell('n', '>Wo', '', true, 'ipH-ipH-W-H-oip-nip-.');
        Cell('n', '>WU', 'H', false, 'ipHipHWHwUn.');
        Cell('n', '>WU', '', true, 'ipH-ipH-W-H-U-nip-.');
        Cell('n', '>WX', 'H', false, 'ipHipHWHwXn.');
        Cell('n', '>WX', '', true, 'ipH-ipH-W-H-X-nip-.');
        Cell('n', '>WW', 'H', false, 'ipHipHWHwWn.');
        Cell('n', '>WW', '', true, 'ipH-ipH-W-H-W-nip-.');
        Cell('n', '>WS', 'H', false, 'ipHipHWrSn.');
        Cell('n', '>WS', '', true, 'ipH-ipH-W-rS-nip-.');
        Cell('n', '>Ws', 'H', false, 'ipHipHWr+sn.');
        Cell('n', '>Ws', '', true, 'ipH-ipH-W-r+s-nip-.');
        Cell('n', '>Wq', 'H', false, 'ipHipHWH!B');
        Cell('n', '>Wq', '', true, 'ipH-ipH-W-H+q+nip-.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Second_n_2()
    begin
        Cell('n', '>So', 'H', false, 'ipHiprSHwon.');
        Cell('n', '>So', '', true, 'ipH-iprS-H-oip-nip-.');
        Cell('n', '>SU', 'H', false, 'ipHiprSHwUn.');
        Cell('n', '>SU', '', true, 'ipH-iprS-H-U-nip-.');
        Cell('n', '>SX', 'H', false, 'ipHiprSHwXn.');
        Cell('n', '>SX', '', true, 'ipH-iprS-H-X-nip-.');
        Cell('n', '>SW', 'H', false, 'ipHiprSHwWn.');
        Cell('n', '>SW', '', true, 'ipH-iprS-H-W-nip-.');
        Cell('n', '>SS', 'H', false, 'ipHiprS!R');
        Cell('n', '>SS', '', true, 'ipH-iprS-!Rip-');
        Cell('n', '>Ss', 'H', false, 'ipHiprS-sn.');
        Cell('n', '>Ss', '', true, 'ipH-iprS--s-nip-.');
        Cell('n', '>Sq', 'H', false, 'ipHiprSH!B');
        Cell('n', '>Sq', '', true, 'ipH-iprS-H+q+nip-.');
        Cell('n', '>qo', 'H', false, 'ipHipHqH!B');
        Cell('n', '>qo', '', true, 'ipH-ipH+q+H+oip-nip-.');
        Cell('n', '>qU', 'H', false, 'ipHipHqH!B');
        Cell('n', '>qU', '', true, 'ipH-ipH+q+H+U+nip-.');
        Cell('n', '>qX', 'H', false, 'ipHipHqHwXn.');
        Cell('n', '>qX', '', true, 'ipH-ipH+q+H-X-nip-.');
        Cell('n', '>qW', 'H', false, 'ipHipHqHwWn.');
        Cell('n', '>qW', '', true, 'ipH-ipH+q+H-W-nip-.');
        Cell('n', '>qS', 'H', false, 'ipHipHqrSn.');
        Cell('n', '>qS', '', true, 'ipH-ipH+q+rS+nip-.');
        Cell('n', '>qs', 'H', false, 'ipHipHqr+sn.');
        Cell('n', '>qs', '', true, 'ipH-ipH+q+r+s+nip-.');
        Cell('n', '>qq', 'H', false, 'ipHipHqH!B');
        Cell('n', '>qq', '', true, 'ipH-ipH+q+H+q+nip-.');
        Cell('n', '>oo', 'H', false, 'ipHipHoipHwon.');
        Cell('n', '>oo', '', true, 'ipH-ipH-oip-H-oip-nip-.');
        Cell('n', '>oU', 'H', false, 'ipHipHoipHwUn.');
        Cell('n', '>oU', '', true, 'ipH-ipH-oip-H-U-nip-.');
        Cell('n', '>oX', 'H', false, 'ipHipHoipHwXn.');
        Cell('n', '>oX', '', true, 'ipH-ipH-oip-H-X-nip-.');
        Cell('n', '>oW', 'H', false, 'ipHipHoipHwWn.');
        Cell('n', '>oW', '', true, 'ipH-ipH-oip-H-W-nip-.');
        Cell('n', '>oS', 'H', false, 'ipHipHoiprSn.');
        Cell('n', '>oS', '', true, 'ipH-ipH-oip-rS-nip-.');
        Cell('n', '>os', 'H', false, 'ipHipHoipr+sn.');
        Cell('n', '>os', '', true, 'ipH-ipH-oip-r+s-nip-.');
        Cell('n', '>oq', 'H', false, 'ipHipHoipH!B');
        Cell('n', '>oq', '', true, 'ipH-ipH-oip-H+q+nip-.');
        Cell('n', '>Uo', 'H', false, 'ipHipHUHwon.');
        Cell('n', '>Uo', '', true, 'ipH-ipH-U-H-oip-nip-.');
        Cell('n', '>UU', 'H', false, 'ipHipHUHwUn.');
        Cell('n', '>UU', '', true, 'ipH-ipH-U-H-U-nip-.');
        Cell('n', '>UX', 'H', false, 'ipHipHUHwXn.');
        Cell('n', '>UX', '', true, 'ipH-ipH-U-H-X-nip-.');
        Cell('n', '>UW', 'H', false, 'ipHipHUHwWn.');
        Cell('n', '>UW', '', true, 'ipH-ipH-U-H-W-nip-.');
        Cell('n', '>US', 'H', false, 'ipHipHUrSn.');
        Cell('n', '>US', '', true, 'ipH-ipH-U-rS-nip-.');
        Cell('n', '>Us', 'H', false, 'ipHipHUr+sn.');
        Cell('n', '>Us', '', true, 'ipH-ipH-U-r+s-nip-.');
        Cell('n', '>Uq', 'H', false, 'ipHipHUH!B');
        Cell('n', '>Uq', '', true, 'ipH-ipH-U-H+q+nip-.');
        Cell('n', '>Co', 'H', false, 'ipHCipHwon.');
        Cell('n', '>Co', '', true, 'ipH-Cip-H-oip-nip-.');
        Cell('n', '>CU', 'H', false, 'ipHCipHwUn.');
        Cell('n', '>CU', '', true, 'ipH-Cip-H-U-nip-.');
        Cell('n', '>CX', 'H', false, 'ipHCipHwXn.');
        Cell('n', '>CX', '', true, 'ipH-Cip-H-X-nip-.');
        Cell('n', '>CW', 'H', false, 'ipHCipHwWn.');
        Cell('n', '>CW', '', true, 'ipH-Cip-H-W-nip-.');
        Cell('n', '>CS', 'H', false, 'ipHCiprSn.');
        Cell('n', '>CS', '', true, 'ipH-Cip-rS-nip-.');
        Cell('n', '>Cs', 'H', false, 'ipHCipr+sn.');
        Cell('n', '>Cs', '', true, 'ipH-Cip-r+s-nip-.');
        Cell('n', '>Cq', 'H', false, 'ipHCipH!B');
        Cell('n', '>Cq', '', true, 'ipH-Cip-H+q+nip-.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Handed_t_1()
    begin
        Cell('t', 'o', 'H', false, 'ipHH!B');
        Cell('t', 'o', '', true, 'ipH+H+oip-tip-.');
        Cell('t', 'U', 'H', false, 'ipHH!B');
        Cell('t', 'U', '', true, 'ipH+H+U+tip-.');
        Cell('t', 'X', 'H', false, 'ipHH!B');
        Cell('t', 'X', '', true, 'ipH+H-X-tip-.');
        Cell('t', 'W', 'H', false, 'ipHH!B');
        Cell('t', 'W', '', true, 'ipH+H-W-tip-.');
        Cell('t', 'S', 'H', false, 'ipHrSt.');
        Cell('t', 'S', '', true, 'ipH+rS+tip-.');
        Cell('t', 's', 'H', false, 'ipHr+st.');
        Cell('t', 's', '', true, 'ipH+r+s+tip-.');
        Cell('t', 'q', 'H', false, 'ipHH!B');
        Cell('t', 'q', '', true, 'ipH+H+q+tip-.');
        Cell('t', '1o', 'H', false, 'ipH1H!B');
        Cell('t', '1o', '', true, 'ipH+1+H+oip-tip-.');
        Cell('t', '1U', 'H', false, 'ipH1H!B');
        Cell('t', '1U', '', true, 'ipH+1+H+U+tip-.');
        Cell('t', '1X', 'H', false, 'ipH1H!B');
        Cell('t', '1X', '', true, 'ipH+1+H-X-tip-.');
        Cell('t', '1W', 'H', false, 'ipH1H!B');
        Cell('t', '1W', '', true, 'ipH+1+H-W-tip-.');
        Cell('t', '1S', 'H', false, 'ipH1rSt.');
        Cell('t', '1S', '', true, 'ipH+1+rS+tip-.');
        Cell('t', '1s', 'H', false, 'ipH1r+st.');
        Cell('t', '1s', '', true, 'ipH+1+r+s+tip-.');
        Cell('t', '1q', 'H', false, 'ipH1H!B');
        Cell('t', '1q', '', true, 'ipH+1+H+q+tip-.');
        Cell('t', '0o', 'H', false, 'ipH0H!B');
        Cell('t', '0o', '', true, 'ipH+0-H-oip-tip-.');
        Cell('t', '0U', 'H', false, 'ipH0H!B');
        Cell('t', '0U', '', true, 'ipH+0-H-U-tip-.');
        Cell('t', '0X', 'H', false, 'ipH0H!B');
        Cell('t', '0X', '', true, 'ipH+0-H-X-tip-.');
        Cell('t', '0W', 'H', false, 'ipH0H!B');
        Cell('t', '0W', '', true, 'ipH+0-H-W-tip-.');
        Cell('t', '0S', 'H', false, 'ipH0rSt.');
        Cell('t', '0S', '', true, 'ipH+0-rS-tip-.');
        Cell('t', '0s', 'H', false, 'ipH0r+st.');
        Cell('t', '0s', '', true, 'ipH+0-r+s-tip-.');
        Cell('t', '0q', 'H', false, 'ipH0H!B');
        Cell('t', '0q', '', true, 'ipH+0-H+q+tip-.');
        Cell('t', 'Xo', 'H', false, 'ipHHXH!B');
        Cell('t', 'Xo', '', true, 'ipH+H-X-H-oip-tip-.');
        Cell('t', 'XU', 'H', false, 'ipHHXH!B');
        Cell('t', 'XU', '', true, 'ipH+H-X-H-U-tip-.');
        Cell('t', 'XX', 'H', false, 'ipHHXH!B');
        Cell('t', 'XX', '', true, 'ipH+H-X-H-X-tip-.');
        Cell('t', 'XW', 'H', false, 'ipHHXH!B');
        Cell('t', 'XW', '', true, 'ipH+H-X-H-W-tip-.');
        Cell('t', 'XS', 'H', false, 'ipHHXrSt.');
        Cell('t', 'XS', '', true, 'ipH+H-X-rS-tip-.');
        Cell('t', 'Xs', 'H', false, 'ipHHXr+st.');
        Cell('t', 'Xs', '', true, 'ipH+H-X-r+s-tip-.');
        Cell('t', 'Xq', 'H', false, 'ipHHXH!B');
        Cell('t', 'Xq', '', true, 'ipH+H-X-H+q+tip-.');
        Cell('t', 'Wo', 'H', false, 'ipHHWH!B');
        Cell('t', 'Wo', '', true, 'ipH+H-W-H-oip-tip-.');
        Cell('t', 'WU', 'H', false, 'ipHHWH!B');
        Cell('t', 'WU', '', true, 'ipH+H-W-H-U-tip-.');
        Cell('t', 'WX', 'H', false, 'ipHHWH!B');
        Cell('t', 'WX', '', true, 'ipH+H-W-H-X-tip-.');
        Cell('t', 'WW', 'H', false, 'ipHHWH!B');
        Cell('t', 'WW', '', true, 'ipH+H-W-H-W-tip-.');
        Cell('t', 'WS', 'H', false, 'ipHHWrSt.');
        Cell('t', 'WS', '', true, 'ipH+H-W-rS-tip-.');
        Cell('t', 'Ws', 'H', false, 'ipHHWr+st.');
        Cell('t', 'Ws', '', true, 'ipH+H-W-r+s-tip-.');
        Cell('t', 'Wq', 'H', false, 'ipHHWH!B');
        Cell('t', 'Wq', '', true, 'ipH+H-W-H+q+tip-.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Handed_t_2()
    begin
        Cell('t', 'So', 'H', false, 'ipHrSH!B');
        Cell('t', 'So', '', true, 'ipH+rS+H+oip-tip-.');
        Cell('t', 'SU', 'H', false, 'ipHrSH!B');
        Cell('t', 'SU', '', true, 'ipH+rS+H+U+tip-.');
        Cell('t', 'SX', 'H', false, 'ipHrSH!B');
        Cell('t', 'SX', '', true, 'ipH+rS+H-X-tip-.');
        Cell('t', 'SW', 'H', false, 'ipHrSH!B');
        Cell('t', 'SW', '', true, 'ipH+rS+H-W-tip-.');
        Cell('t', 'SS', 'H', false, 'ipHrS!R');
        Cell('t', 'SS', '', true, 'ipH+rS+!Rip-');
        Cell('t', 'Ss', 'H', false, 'ipHrS-st.');
        Cell('t', 'Ss', '', true, 'ipH+rS+-s+tip-.');
        Cell('t', 'Sq', 'H', false, 'ipHrSH!B');
        Cell('t', 'Sq', '', true, 'ipH+rS+H+q+tip-.');
        Cell('t', 'qo', 'H', false, 'ipHHqH!B');
        Cell('t', 'qo', '', true, 'ipH+H+q+H+oip-tip-.');
        Cell('t', 'qU', 'H', false, 'ipHHqH!B');
        Cell('t', 'qU', '', true, 'ipH+H+q+H+U+tip-.');
        Cell('t', 'qX', 'H', false, 'ipHHqH!B');
        Cell('t', 'qX', '', true, 'ipH+H+q+H-X-tip-.');
        Cell('t', 'qW', 'H', false, 'ipHHqH!B');
        Cell('t', 'qW', '', true, 'ipH+H+q+H-W-tip-.');
        Cell('t', 'qS', 'H', false, 'ipHHqrSt.');
        Cell('t', 'qS', '', true, 'ipH+H+q+rS+tip-.');
        Cell('t', 'qs', 'H', false, 'ipHHqr+st.');
        Cell('t', 'qs', '', true, 'ipH+H+q+r+s+tip-.');
        Cell('t', 'qq', 'H', false, 'ipHHqH!B');
        Cell('t', 'qq', '', true, 'ipH+H+q+H+q+tip-.');
        Cell('t', 'oo', 'H', false, 'ipHHoipH!B');
        Cell('t', 'oo', '', true, 'ipH+H+oip-H-oip-tip-.');
        Cell('t', 'oU', 'H', false, 'ipHHoipH!B');
        Cell('t', 'oU', '', true, 'ipH+H+oip-H-U-tip-.');
        Cell('t', 'oX', 'H', false, 'ipHHoipH!B');
        Cell('t', 'oX', '', true, 'ipH+H+oip-H-X-tip-.');
        Cell('t', 'oW', 'H', false, 'ipHHoipH!B');
        Cell('t', 'oW', '', true, 'ipH+H+oip-H-W-tip-.');
        Cell('t', 'oS', 'H', false, 'ipHHoiprSt.');
        Cell('t', 'oS', '', true, 'ipH+H+oip-rS-tip-.');
        Cell('t', 'os', 'H', false, 'ipHHoipr+st.');
        Cell('t', 'os', '', true, 'ipH+H+oip-r+s-tip-.');
        Cell('t', 'oq', 'H', false, 'ipHHoipH!B');
        Cell('t', 'oq', '', true, 'ipH+H+oip-H+q+tip-.');
        Cell('t', 'Uo', 'H', false, 'ipHHUH!B');
        Cell('t', 'Uo', '', true, 'ipH+H+U+H+oip-tip-.');
        Cell('t', 'UU', 'H', false, 'ipHHUH!B');
        Cell('t', 'UU', '', true, 'ipH+H+U+H+U+tip-.');
        Cell('t', 'UX', 'H', false, 'ipHHUH!B');
        Cell('t', 'UX', '', true, 'ipH+H+U+H-X-tip-.');
        Cell('t', 'UW', 'H', false, 'ipHHUH!B');
        Cell('t', 'UW', '', true, 'ipH+H+U+H-W-tip-.');
        Cell('t', 'US', 'H', false, 'ipHHUrSt.');
        Cell('t', 'US', '', true, 'ipH+H+U+rS+tip-.');
        Cell('t', 'Us', 'H', false, 'ipHHUr+st.');
        Cell('t', 'Us', '', true, 'ipH+H+U+r+s+tip-.');
        Cell('t', 'Uq', 'H', false, 'ipHHUH!B');
        Cell('t', 'Uq', '', true, 'ipH+H+U+H+q+tip-.');
        Cell('t', 'Co', 'H', false, 'ipHCipH!B');
        Cell('t', 'Co', '', true, 'ipH+Cip-H-oip-tip-.');
        Cell('t', 'CU', 'H', false, 'ipHCipH!B');
        Cell('t', 'CU', '', true, 'ipH+Cip-H-U-tip-.');
        Cell('t', 'CX', 'H', false, 'ipHCipH!B');
        Cell('t', 'CX', '', true, 'ipH+Cip-H-X-tip-.');
        Cell('t', 'CW', 'H', false, 'ipHCipH!B');
        Cell('t', 'CW', '', true, 'ipH+Cip-H-W-tip-.');
        Cell('t', 'CS', 'H', false, 'ipHCiprSt.');
        Cell('t', 'CS', '', true, 'ipH+Cip-rS-tip-.');
        Cell('t', 'Cs', 'H', false, 'ipHCipr+st.');
        Cell('t', 'Cs', '', true, 'ipH+Cip-r+s-tip-.');
        Cell('t', 'Cq', 'H', false, 'ipHCipH!B');
        Cell('t', 'Cq', '', true, 'ipH+Cip-H+q+tip-.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Second_t_1()
    begin
        Cell('t', '>o', 'H', false, 'ipHipH!B');
        Cell('t', '>o', '', true, 'ipH+ipH-oip-tip-.');
        Cell('t', '>U', 'H', false, 'ipHipH!B');
        Cell('t', '>U', '', true, 'ipH+ipH-U-tip-.');
        Cell('t', '>X', 'H', false, 'ipHipH!B');
        Cell('t', '>X', '', true, 'ipH+ipH-X-tip-.');
        Cell('t', '>W', 'H', false, 'ipHipH!B');
        Cell('t', '>W', '', true, 'ipH+ipH-W-tip-.');
        Cell('t', '>S', 'H', false, 'ipHiprSt.');
        Cell('t', '>S', '', true, 'ipH+iprS-tip-.');
        Cell('t', '>s', 'H', false, 'ipHipr+st.');
        Cell('t', '>s', '', true, 'ipH+ipr+s-tip-.');
        Cell('t', '>q', 'H', false, 'ipHipH!B');
        Cell('t', '>q', '', true, 'ipH+ipH+q+tip-.');
        Cell('t', '>1o', 'H', false, 'ipHip1H!B');
        Cell('t', '>1o', '', true, 'ipH+ip1+H+oip-tip-.');
        Cell('t', '>1U', 'H', false, 'ipHip1H!B');
        Cell('t', '>1U', '', true, 'ipH+ip1+H+U+tip-.');
        Cell('t', '>1X', 'H', false, 'ipHip1H!B');
        Cell('t', '>1X', '', true, 'ipH+ip1+H-X-tip-.');
        Cell('t', '>1W', 'H', false, 'ipHip1H!B');
        Cell('t', '>1W', '', true, 'ipH+ip1+H-W-tip-.');
        Cell('t', '>1S', 'H', false, 'ipHip1rSt.');
        Cell('t', '>1S', '', true, 'ipH+ip1+rS+tip-.');
        Cell('t', '>1s', 'H', false, 'ipHip1r+st.');
        Cell('t', '>1s', '', true, 'ipH+ip1+r+s+tip-.');
        Cell('t', '>1q', 'H', false, 'ipHip1H!B');
        Cell('t', '>1q', '', true, 'ipH+ip1+H+q+tip-.');
        Cell('t', '>0o', 'H', false, 'ipHip0H!B');
        Cell('t', '>0o', '', true, 'ipH+ip0-H-oip-tip-.');
        Cell('t', '>0U', 'H', false, 'ipHip0H!B');
        Cell('t', '>0U', '', true, 'ipH+ip0-H-U-tip-.');
        Cell('t', '>0X', 'H', false, 'ipHip0H!B');
        Cell('t', '>0X', '', true, 'ipH+ip0-H-X-tip-.');
        Cell('t', '>0W', 'H', false, 'ipHip0H!B');
        Cell('t', '>0W', '', true, 'ipH+ip0-H-W-tip-.');
        Cell('t', '>0S', 'H', false, 'ipHip0rSt.');
        Cell('t', '>0S', '', true, 'ipH+ip0-rS-tip-.');
        Cell('t', '>0s', 'H', false, 'ipHip0r+st.');
        Cell('t', '>0s', '', true, 'ipH+ip0-r+s-tip-.');
        Cell('t', '>0q', 'H', false, 'ipHip0H!B');
        Cell('t', '>0q', '', true, 'ipH+ip0-H+q+tip-.');
        Cell('t', '>Xo', 'H', false, 'ipHipHXH!B');
        Cell('t', '>Xo', '', true, 'ipH+ipH-X-H-oip-tip-.');
        Cell('t', '>XU', 'H', false, 'ipHipHXH!B');
        Cell('t', '>XU', '', true, 'ipH+ipH-X-H-U-tip-.');
        Cell('t', '>XX', 'H', false, 'ipHipHXH!B');
        Cell('t', '>XX', '', true, 'ipH+ipH-X-H-X-tip-.');
        Cell('t', '>XW', 'H', false, 'ipHipHXH!B');
        Cell('t', '>XW', '', true, 'ipH+ipH-X-H-W-tip-.');
        Cell('t', '>XS', 'H', false, 'ipHipHXrSt.');
        Cell('t', '>XS', '', true, 'ipH+ipH-X-rS-tip-.');
        Cell('t', '>Xs', 'H', false, 'ipHipHXr+st.');
        Cell('t', '>Xs', '', true, 'ipH+ipH-X-r+s-tip-.');
        Cell('t', '>Xq', 'H', false, 'ipHipHXH!B');
        Cell('t', '>Xq', '', true, 'ipH+ipH-X-H+q+tip-.');
        Cell('t', '>Wo', 'H', false, 'ipHipHWH!B');
        Cell('t', '>Wo', '', true, 'ipH+ipH-W-H-oip-tip-.');
        Cell('t', '>WU', 'H', false, 'ipHipHWH!B');
        Cell('t', '>WU', '', true, 'ipH+ipH-W-H-U-tip-.');
        Cell('t', '>WX', 'H', false, 'ipHipHWH!B');
        Cell('t', '>WX', '', true, 'ipH+ipH-W-H-X-tip-.');
        Cell('t', '>WW', 'H', false, 'ipHipHWH!B');
        Cell('t', '>WW', '', true, 'ipH+ipH-W-H-W-tip-.');
        Cell('t', '>WS', 'H', false, 'ipHipHWrSt.');
        Cell('t', '>WS', '', true, 'ipH+ipH-W-rS-tip-.');
        Cell('t', '>Ws', 'H', false, 'ipHipHWr+st.');
        Cell('t', '>Ws', '', true, 'ipH+ipH-W-r+s-tip-.');
        Cell('t', '>Wq', 'H', false, 'ipHipHWH!B');
        Cell('t', '>Wq', '', true, 'ipH+ipH-W-H+q+tip-.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Second_t_2()
    begin
        Cell('t', '>So', 'H', false, 'ipHiprSH!B');
        Cell('t', '>So', '', true, 'ipH+iprS-H-oip-tip-.');
        Cell('t', '>SU', 'H', false, 'ipHiprSH!B');
        Cell('t', '>SU', '', true, 'ipH+iprS-H-U-tip-.');
        Cell('t', '>SX', 'H', false, 'ipHiprSH!B');
        Cell('t', '>SX', '', true, 'ipH+iprS-H-X-tip-.');
        Cell('t', '>SW', 'H', false, 'ipHiprSH!B');
        Cell('t', '>SW', '', true, 'ipH+iprS-H-W-tip-.');
        Cell('t', '>SS', 'H', false, 'ipHiprS!R');
        Cell('t', '>SS', '', true, 'ipH+iprS-!Rip-');
        Cell('t', '>Ss', 'H', false, 'ipHiprS-st.');
        Cell('t', '>Ss', '', true, 'ipH+iprS--s-tip-.');
        Cell('t', '>Sq', 'H', false, 'ipHiprSH!B');
        Cell('t', '>Sq', '', true, 'ipH+iprS-H+q+tip-.');
        Cell('t', '>qo', 'H', false, 'ipHipHqH!B');
        Cell('t', '>qo', '', true, 'ipH+ipH+q+H+oip-tip-.');
        Cell('t', '>qU', 'H', false, 'ipHipHqH!B');
        Cell('t', '>qU', '', true, 'ipH+ipH+q+H+U+tip-.');
        Cell('t', '>qX', 'H', false, 'ipHipHqH!B');
        Cell('t', '>qX', '', true, 'ipH+ipH+q+H-X-tip-.');
        Cell('t', '>qW', 'H', false, 'ipHipHqH!B');
        Cell('t', '>qW', '', true, 'ipH+ipH+q+H-W-tip-.');
        Cell('t', '>qS', 'H', false, 'ipHipHqrSt.');
        Cell('t', '>qS', '', true, 'ipH+ipH+q+rS+tip-.');
        Cell('t', '>qs', 'H', false, 'ipHipHqr+st.');
        Cell('t', '>qs', '', true, 'ipH+ipH+q+r+s+tip-.');
        Cell('t', '>qq', 'H', false, 'ipHipHqH!B');
        Cell('t', '>qq', '', true, 'ipH+ipH+q+H+q+tip-.');
        Cell('t', '>oo', 'H', false, 'ipHipHoipH!B');
        Cell('t', '>oo', '', true, 'ipH+ipH-oip-H-oip-tip-.');
        Cell('t', '>oU', 'H', false, 'ipHipHoipH!B');
        Cell('t', '>oU', '', true, 'ipH+ipH-oip-H-U-tip-.');
        Cell('t', '>oX', 'H', false, 'ipHipHoipH!B');
        Cell('t', '>oX', '', true, 'ipH+ipH-oip-H-X-tip-.');
        Cell('t', '>oW', 'H', false, 'ipHipHoipH!B');
        Cell('t', '>oW', '', true, 'ipH+ipH-oip-H-W-tip-.');
        Cell('t', '>oS', 'H', false, 'ipHipHoiprSt.');
        Cell('t', '>oS', '', true, 'ipH+ipH-oip-rS-tip-.');
        Cell('t', '>os', 'H', false, 'ipHipHoipr+st.');
        Cell('t', '>os', '', true, 'ipH+ipH-oip-r+s-tip-.');
        Cell('t', '>oq', 'H', false, 'ipHipHoipH!B');
        Cell('t', '>oq', '', true, 'ipH+ipH-oip-H+q+tip-.');
        Cell('t', '>Uo', 'H', false, 'ipHipHUH!B');
        Cell('t', '>Uo', '', true, 'ipH+ipH-U-H-oip-tip-.');
        Cell('t', '>UU', 'H', false, 'ipHipHUH!B');
        Cell('t', '>UU', '', true, 'ipH+ipH-U-H-U-tip-.');
        Cell('t', '>UX', 'H', false, 'ipHipHUH!B');
        Cell('t', '>UX', '', true, 'ipH+ipH-U-H-X-tip-.');
        Cell('t', '>UW', 'H', false, 'ipHipHUH!B');
        Cell('t', '>UW', '', true, 'ipH+ipH-U-H-W-tip-.');
        Cell('t', '>US', 'H', false, 'ipHipHUrSt.');
        Cell('t', '>US', '', true, 'ipH+ipH-U-rS-tip-.');
        Cell('t', '>Us', 'H', false, 'ipHipHUr+st.');
        Cell('t', '>Us', '', true, 'ipH+ipH-U-r+s-tip-.');
        Cell('t', '>Uq', 'H', false, 'ipHipHUH!B');
        Cell('t', '>Uq', '', true, 'ipH+ipH-U-H+q+tip-.');
        Cell('t', '>Co', 'H', false, 'ipHCipH!B');
        Cell('t', '>Co', '', true, 'ipH+Cip-H-oip-tip-.');
        Cell('t', '>CU', 'H', false, 'ipHCipH!B');
        Cell('t', '>CU', '', true, 'ipH+Cip-H-U-tip-.');
        Cell('t', '>CX', 'H', false, 'ipHCipH!B');
        Cell('t', '>CX', '', true, 'ipH+Cip-H-X-tip-.');
        Cell('t', '>CW', 'H', false, 'ipHCipH!B');
        Cell('t', '>CW', '', true, 'ipH+Cip-H-W-tip-.');
        Cell('t', '>CS', 'H', false, 'ipHCiprSt.');
        Cell('t', '>CS', '', true, 'ipH+Cip-rS-tip-.');
        Cell('t', '>Cs', 'H', false, 'ipHCipr+st.');
        Cell('t', '>Cs', '', true, 'ipH+Cip-r+s-tip-.');
        Cell('t', '>Cq', 'H', false, 'ipHCipH!B');
        Cell('t', '>Cq', '', true, 'ipH+Cip-H+q+tip-.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Entry_1()
    begin
        Cell('1U', 'o', 'H', false, 'ip1HH!B');
        Cell('1U', 'o', '', true, 'ip1+H+H+oip-U+.');
        Cell('1U', 'U', 'H', false, 'ip1HH!B');
        Cell('1U', 'U', '', true, 'ip1+H+H+U+U+.');
        Cell('1U', 'Xo', 'H', false, 'ip1HHXH!B');
        Cell('1U', 'Xo', '', true, 'ip1+H+H-X-H-oip-U-.');
        Cell('1U', 'XU', 'H', false, 'ip1HHXH!B');
        Cell('1U', 'XU', '', true, 'ip1+H+H-X-H-U-U-.');
        Cell('1U', 'Wo', 'H', false, 'ip1HHWH!B');
        Cell('1U', 'Wo', '', true, 'ip1+H+H-W-H-oip-U-.');
        Cell('1U', 'WU', 'H', false, 'ip1HHWH!B');
        Cell('1U', 'WU', '', true, 'ip1+H+H-W-H-U-U-.');
        Cell('1U', 'So', 'H', false, 'ip1HrSH!B');
        Cell('1U', 'So', '', true, 'ip1+H+rS+H+oip-U+.');
        Cell('1U', 'SU', 'H', false, 'ip1HrSH!B');
        Cell('1U', 'SU', '', true, 'ip1+H+rS+H+U+U+.');
        Cell('1U', 'qo', 'H', false, 'ip1HHqH!B');
        Cell('1U', 'qo', '', true, 'ip1+H+H+q+H+oip-U+.');
        Cell('1U', 'qU', 'H', false, 'ip1HHqH!B');
        Cell('1U', 'qU', '', true, 'ip1+H+H+q+H+U+U+.');
        Cell('1U', 'oo', 'H', false, 'ip1HHoipH!B');
        Cell('1U', 'oo', '', true, 'ip1+H+H+oip-H-oip-U+.');
        Cell('1U', 'oU', 'H', false, 'ip1HHoipH!B');
        Cell('1U', 'oU', '', true, 'ip1+H+H+oip-H-U-U+.');
        Cell('1U', 'Uo', 'H', false, 'ip1HHUH!B');
        Cell('1U', 'Uo', '', true, 'ip1+H+H+U+H+oip-U+.');
        Cell('1U', 'UU', 'H', false, 'ip1HHUH!B');
        Cell('1U', 'UU', '', true, 'ip1+H+H+U+H+U+U+.');
        Cell('U', 'o', 'H', false, 'ipHHwoU.');
        Cell('U', 'o', '', true, 'ipH-H-oip-U-.');
        Cell('U', 'U', 'H', false, 'ipHHwUU.');
        Cell('U', 'U', '', true, 'ipH-H-U-U-.');
        Cell('U', 'Xo', 'H', false, 'ipHHXHwoU.');
        Cell('U', 'Xo', '', true, 'ipH-H-X-H-oip-U-.');
        Cell('U', 'XU', 'H', false, 'ipHHXHwUU.');
        Cell('U', 'XU', '', true, 'ipH-H-X-H-U-U-.');
        Cell('U', 'Wo', 'H', false, 'ipHHWHwoU.');
        Cell('U', 'Wo', '', true, 'ipH-H-W-H-oip-U-.');
        Cell('U', 'WU', 'H', false, 'ipHHWHwUU.');
        Cell('U', 'WU', '', true, 'ipH-H-W-H-U-U-.');
        Cell('U', 'So', 'H', false, 'ipHrSHwoU.');
        Cell('U', 'So', '', true, 'ipH-rS-H-oip-U-.');
        Cell('U', 'SU', 'H', false, 'ipHrSHwUU.');
        Cell('U', 'SU', '', true, 'ipH-rS-H-U-U-.');
        Cell('U', 'qo', 'H', false, 'ipHHqH!B');
        Cell('U', 'qo', '', true, 'ipH-H+q+H+oip-U+.');
        Cell('U', 'qU', 'H', false, 'ipHHqH!B');
        Cell('U', 'qU', '', true, 'ipH-H+q+H+U+U+.');
        Cell('U', 'oo', 'H', false, 'ipHHoipHwoU.');
        Cell('U', 'oo', '', true, 'ipH-H-oip-H-oip-U-.');
        Cell('U', 'oU', 'H', false, 'ipHHoipHwUU.');
        Cell('U', 'oU', '', true, 'ipH-H-oip-H-U-U-.');
        Cell('U', 'Uo', 'H', false, 'ipHHUHwoU.');
        Cell('U', 'Uo', '', true, 'ipH-H-U-H-oip-U-.');
        Cell('U', 'UU', 'H', false, 'ipHHUHwUU.');
        Cell('U', 'UU', '', true, 'ipH-H-U-H-U-U-.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Entry_2()
    begin
        Cell('1o', 'o', 'H', false, 'ip1HH!B');
        Cell('1o', 'o', '', true, 'ip1+H+H+oip-oip-.');
        Cell('1o', 'U', 'H', false, 'ip1HH!B');
        Cell('1o', 'U', '', true, 'ip1+H+H+U+oip-.');
        Cell('1o', 'Xo', 'H', false, 'ip1HHXH!B');
        Cell('1o', 'Xo', '', true, 'ip1+H+H-X-H-oip-oip-.');
        Cell('1o', 'XU', 'H', false, 'ip1HHXH!B');
        Cell('1o', 'XU', '', true, 'ip1+H+H-X-H-U-oip-.');
        Cell('1o', 'Wo', 'H', false, 'ip1HHWH!B');
        Cell('1o', 'Wo', '', true, 'ip1+H+H-W-H-oip-oip-.');
        Cell('1o', 'WU', 'H', false, 'ip1HHWH!B');
        Cell('1o', 'WU', '', true, 'ip1+H+H-W-H-U-oip-.');
        Cell('1o', 'So', 'H', false, 'ip1HrSH!B');
        Cell('1o', 'So', '', true, 'ip1+H+rS+H+oip-oip-.');
        Cell('1o', 'SU', 'H', false, 'ip1HrSH!B');
        Cell('1o', 'SU', '', true, 'ip1+H+rS+H+U+oip-.');
        Cell('1o', 'qo', 'H', false, 'ip1HHqH!B');
        Cell('1o', 'qo', '', true, 'ip1+H+H+q+H+oip-oip-.');
        Cell('1o', 'qU', 'H', false, 'ip1HHqH!B');
        Cell('1o', 'qU', '', true, 'ip1+H+H+q+H+U+oip-.');
        Cell('1o', 'oo', 'H', false, 'ip1HHoipH!B');
        Cell('1o', 'oo', '', true, 'ip1+H+H+oip-H-oip-oip-.');
        Cell('1o', 'oU', 'H', false, 'ip1HHoipH!B');
        Cell('1o', 'oU', '', true, 'ip1+H+H+oip-H-U-oip-.');
        Cell('1o', 'Uo', 'H', false, 'ip1HHUH!B');
        Cell('1o', 'Uo', '', true, 'ip1+H+H+U+H+oip-oip-.');
        Cell('1o', 'UU', 'H', false, 'ip1HHUH!B');
        Cell('1o', 'UU', '', true, 'ip1+H+H+U+H+U+oip-.');
        Cell('Q', 'o', 'H', false, 'ipHH!B');
        Cell('Q', 'o', '', true, 'ipH+H+oip-Qip-.');
        Cell('Q', 'U', 'H', false, 'ipHH!B');
        Cell('Q', 'U', '', true, 'ipH+H+U+Qip-.');
        Cell('Q', 'Xo', 'H', false, 'ipHHXH!B');
        Cell('Q', 'Xo', '', true, 'ipH+H-X-H-oip-Qip-.');
        Cell('Q', 'XU', 'H', false, 'ipHHXH!B');
        Cell('Q', 'XU', '', true, 'ipH+H-X-H-U-Qip-.');
        Cell('Q', 'Wo', 'H', false, 'ipHHWH!B');
        Cell('Q', 'Wo', '', true, 'ipH+H-W-H-oip-Qip-.');
        Cell('Q', 'WU', 'H', false, 'ipHHWH!B');
        Cell('Q', 'WU', '', true, 'ipH+H-W-H-U-Qip-.');
        Cell('Q', 'So', 'H', false, 'ipHrSH!B');
        Cell('Q', 'So', '', true, 'ipH+rS+H+oip-Qip-.');
        Cell('Q', 'SU', 'H', false, 'ipHrSH!B');
        Cell('Q', 'SU', '', true, 'ipH+rS+H+U+Qip-.');
        Cell('Q', 'qo', 'H', false, 'ipHHqH!B');
        Cell('Q', 'qo', '', true, 'ipH+H+q+H+oip-Qip-.');
        Cell('Q', 'qU', 'H', false, 'ipHHqH!B');
        Cell('Q', 'qU', '', true, 'ipH+H+q+H+U+Qip-.');
        Cell('Q', 'oo', 'H', false, 'ipHHoipH!B');
        Cell('Q', 'oo', '', true, 'ipH+H+oip-H-oip-Qip-.');
        Cell('Q', 'oU', 'H', false, 'ipHHoipH!B');
        Cell('Q', 'oU', '', true, 'ipH+H+oip-H-U-Qip-.');
        Cell('Q', 'Uo', 'H', false, 'ipHHUH!B');
        Cell('Q', 'Uo', '', true, 'ipH+H+U+H+oip-Qip-.');
        Cell('Q', 'UU', 'H', false, 'ipHHUH!B');
        Cell('Q', 'UU', '', true, 'ipH+H+U+H+U+Qip-.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Entry_3()
    begin
        Cell('q', 'o', 'H', false, 'ipHH!B');
        Cell('q', 'o', '', true, 'ipH+H+oip-q+.');
        Cell('q', 'U', 'H', false, 'ipHH!B');
        Cell('q', 'U', '', true, 'ipH+H+U+q+.');
        Cell('q', 'Xo', 'H', false, 'ipHHXH!B');
        Cell('q', 'Xo', '', true, 'ipH+H-X-H-oip-q-.');
        Cell('q', 'XU', 'H', false, 'ipHHXH!B');
        Cell('q', 'XU', '', true, 'ipH+H-X-H-U-q-.');
        Cell('q', 'Wo', 'H', false, 'ipHHWH!B');
        Cell('q', 'Wo', '', true, 'ipH+H-W-H-oip-q-.');
        Cell('q', 'WU', 'H', false, 'ipHHWH!B');
        Cell('q', 'WU', '', true, 'ipH+H-W-H-U-q-.');
        Cell('q', 'So', 'H', false, 'ipHrSH!B');
        Cell('q', 'So', '', true, 'ipH+rS+H+oip-q+.');
        Cell('q', 'SU', 'H', false, 'ipHrSH!B');
        Cell('q', 'SU', '', true, 'ipH+rS+H+U+q+.');
        Cell('q', 'qo', 'H', false, 'ipHHqH!B');
        Cell('q', 'qo', '', true, 'ipH+H+q+H+oip-q+.');
        Cell('q', 'qU', 'H', false, 'ipHHqH!B');
        Cell('q', 'qU', '', true, 'ipH+H+q+H+U+q+.');
        Cell('q', 'oo', 'H', false, 'ipHHoipH!B');
        Cell('q', 'oo', '', true, 'ipH+H+oip-H-oip-q+.');
        Cell('q', 'oU', 'H', false, 'ipHHoipH!B');
        Cell('q', 'oU', '', true, 'ipH+H+oip-H-U-q+.');
        Cell('q', 'Uo', 'H', false, 'ipHHUH!B');
        Cell('q', 'Uo', '', true, 'ipH+H+U+H+oip-q+.');
        Cell('q', 'UU', 'H', false, 'ipHHUH!B');
        Cell('q', 'UU', '', true, 'ipH+H+U+H+U+q+.');
        Check();
    end;

    local procedure Cell(TestPlan: Text; HandlerPlan: Text; Arm: Text; Getter: Boolean; Expected: Text)
    var
        V: Report "RST Off";
        Row: Record "RST Row";
        Target: Record "RST Target" temporary;
        OutStr: OutStream;
        Step: Text[1];
        I: Integer;
        Got: Text;
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        Target.Data.CreateOutStream(OutStr);
        Log.Set(HandlerPlan, Arm, Getter);
        I := 1;
        repeat
            asserterror
            begin
                while I <= StrLen(TestPlan) do begin
                    Step := CopyStr(TestPlan, I, 1);
                    I += 1;
                    if I > StrLen(TestPlan) then
                        Log.LastStep('T');
                    case Step of
                        '1': V.UseRequestPage(true);
                        '0': V.UseRequestPage(false);
                        'X': V.Execute('');
                        'W': V.Print('');
                        'S': V.SaveAs('', ReportFormat::Xml, OutStr);
                        's': Log.Flag(V.SaveAs('', ReportFormat::Xml, OutStr));
                        'q': Log.Add(V.RunRequestPage());
                        'o': V.Run();
                        'U': V.RunModal();
                        'C': Clear(V);
                        'n': Report.RunModal(Report::"RST Off");
                        'f': Report.RunModal(Report::"RST Off", false, false);
                        't': Report.RunModal(Report::"RST Off", true, false);
                        'r': Report.Run(Report::"RST Off");
                        'g': Report.Run(Report::"RST Off", false, false);
                        'Q': Log.Add(Report.RunRequestPage(Report::"RST Off"));
                    end;
                    Log.Add(Step);
                    if Log.Getter() then
                        Log.Flag(V.UseRequestPage());
                end;
                Error('end');
            end;
            Log.Ended();
            if Getter and (GetLastErrorText() <> 'end') then
                Log.Flag(V.UseRequestPage());
        until I > StrLen(TestPlan);
        Got := Log.Take();
        if Got = Expected then
            Every.Append('|=')
        else begin
            Every.Append('|' + Got);
            Bad := true;
        end;
    end;

    local procedure Check()
    var
        Cells: Text;
        Failed: Boolean;
    begin
        Log.SetQuiet();
        Report.RunModal(Report::"RST Off");
        Cells := Every.ToText();
        Failed := Bad;
        Every.Clear();
        Bad := false;
        if Failed then
            Error('%1', 'cells ' + Cells);
    end;

    [ReportHandler]
    procedure Handler(var Rep: Report "RST Off")
    var
        Mine: Report "RST Off";
        Row: Record "RST Row";
        Target: Record "RST Target" temporary;
        OutStr: OutStream;
        Plan: Text;
        Step: Text[1];
        I: Integer;
        N: Integer;
        OnMine: Boolean;
    begin
        if Log.Quiet() then
            exit;
        N := Log.NextCall();
        Log.Add('H');
        if Log.Getter() then
            Log.Flag(Rep.UseRequestPage());
        Plan := Log.GetPlan();
        if (N > 1) or (Plan = '') then begin
            if Log.Armed() then begin
                Row.Id := 100 + N;
                Row.Insert();
                Log.Add('w');
            end;
            exit;
        end;
        Target.Data.CreateOutStream(OutStr);
        for I := 1 to StrLen(Plan) do begin
            Step := CopyStr(Plan, I, 1);
            if I = StrLen(Plan) then
                Log.LastStep('H');
            if Step = '>' then
                OnMine := true
            else
                if OnMine then begin
                    case Step of
                        '1': Mine.UseRequestPage(true);
                        '0': Mine.UseRequestPage(false);
                        'X': Mine.Execute('');
                        'W': Mine.Print('');
                        'S': Mine.SaveAs('', ReportFormat::Xml, OutStr);
                        's': Log.Flag(Mine.SaveAs('', ReportFormat::Xml, OutStr));
                        'q': Log.Add(Mine.RunRequestPage());
                        'o': Mine.Run();
                        'U': Mine.RunModal();
                        'C': Clear(Mine);
                        'n': Report.RunModal(Report::"RST Off");
                        'f': Report.RunModal(Report::"RST Off", false, false);
                        't': Report.RunModal(Report::"RST Off", true, false);
                        'r': Report.Run(Report::"RST Off");
                        'g': Report.Run(Report::"RST Off", false, false);
                        'Q': Log.Add(Report.RunRequestPage(Report::"RST Off"));
                    end;
                    Log.Add(Step);
                    if Log.Getter() then
                        Log.Flag(Mine.UseRequestPage());
                end else begin
                    case Step of
                        '1': Rep.UseRequestPage(true);
                        '0': Rep.UseRequestPage(false);
                        'X': Rep.Execute('');
                        'W': Rep.Print('');
                        'S': Rep.SaveAs('', ReportFormat::Xml, OutStr);
                        's': Log.Flag(Rep.SaveAs('', ReportFormat::Xml, OutStr));
                        'q': Log.Add(Rep.RunRequestPage());
                        'o': Rep.Run();
                        'U': Rep.RunModal();
                        'C': Clear(Rep);
                        'n': Report.RunModal(Report::"RST Off");
                        'f': Report.RunModal(Report::"RST Off", false, false);
                        't': Report.RunModal(Report::"RST Off", true, false);
                        'r': Report.Run(Report::"RST Off");
                        'g': Report.Run(Report::"RST Off", false, false);
                        'Q': Log.Add(Report.RunRequestPage(Report::"RST Off"));
                    end;
                    Log.Add(Step);
                    if Log.Getter() then
                        Log.Flag(Rep.UseRequestPage());
                end;
        end;
    end;

    var
        Log: Codeunit "RST Log";
        Every: TextBuilder;
        Bad: Boolean;
}

codeunit 95023 "RST Bare Tests"
{
    Subtype = Test;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Test_1()
    begin
        Cell('o', '', 'T', false, 'iH!B');
        Cell('o', '', '', true, 'iH+oi+.');
        Cell('U', '', 'T', false, 'iH!B');
        Cell('U', '', '', true, 'iH+U+.');
        Cell('X', '', 'T', false, 'iHwX.');
        Cell('X', '', '', true, 'iH-X-.');
        Cell('W', '', 'T', false, 'iHwW.');
        Cell('W', '', '', true, 'iH-W-.');
        Cell('S', '', 'T', false, 'irS.');
        Cell('S', '', '', true, 'irS+.');
        Cell('s', '', 'T', false, 'ir+s.');
        Cell('s', '', '', true, 'ir+s+.');
        Cell('q', '', 'T', false, 'iH!B');
        Cell('q', '', '', true, 'iH+q+.');
        Cell('1o', '', 'T', false, 'i1H!B');
        Cell('1o', '', '', true, 'i1+H+oi+.');
        Cell('1U', '', 'T', false, 'i1H!B');
        Cell('1U', '', '', true, 'i1+H+U+.');
        Cell('1X', '', 'T', false, 'i1HwX.');
        Cell('1X', '', '', true, 'i1+H-X-.');
        Cell('1W', '', 'T', false, 'i1HwW.');
        Cell('1W', '', '', true, 'i1+H-W-.');
        Cell('1S', '', 'T', false, 'i1rS.');
        Cell('1S', '', '', true, 'i1+rS+.');
        Cell('1s', '', 'T', false, 'i1r+s.');
        Cell('1s', '', '', true, 'i1+r+s+.');
        Cell('1q', '', 'T', false, 'i1H!B');
        Cell('1q', '', '', true, 'i1+H+q+.');
        Cell('0o', '', 'T', false, 'i0Hwo.');
        Cell('0o', '', '', true, 'i0-H-oi+.');
        Cell('0U', '', 'T', false, 'i0HwU.');
        Cell('0U', '', '', true, 'i0-H-U-.');
        Cell('0X', '', 'T', false, 'i0HwX.');
        Cell('0X', '', '', true, 'i0-H-X-.');
        Cell('0W', '', 'T', false, 'i0HwW.');
        Cell('0W', '', '', true, 'i0-H-W-.');
        Cell('0S', '', 'T', false, 'i0rS.');
        Cell('0S', '', '', true, 'i0-rS-.');
        Cell('0s', '', 'T', false, 'i0r+s.');
        Cell('0s', '', '', true, 'i0-r+s-.');
        Cell('0q', '', 'T', false, 'i0H!B');
        Cell('0q', '', '', true, 'i0-H+q+.');
        Cell('Xo', '', 'T', false, 'iHXHwo.');
        Cell('Xo', '', '', true, 'iH-X-H-oi+.');
        Cell('XU', '', 'T', false, 'iHXHwU.');
        Cell('XU', '', '', true, 'iH-X-H-U-.');
        Cell('XX', '', 'T', false, 'iHXHwX.');
        Cell('XX', '', '', true, 'iH-X-H-X-.');
        Cell('XW', '', 'T', false, 'iHXHwW.');
        Cell('XW', '', '', true, 'iH-X-H-W-.');
        Cell('XS', '', 'T', false, 'iHXrS.');
        Cell('XS', '', '', true, 'iH-X-rS-.');
        Cell('Xs', '', 'T', false, 'iHXr+s.');
        Cell('Xs', '', '', true, 'iH-X-r+s-.');
        Cell('Xq', '', 'T', false, 'iHXH!B');
        Cell('Xq', '', '', true, 'iH-X-H+q+.');
        Cell('Wo', '', 'T', false, 'iHWHwo.');
        Cell('Wo', '', '', true, 'iH-W-H-oi+.');
        Cell('WU', '', 'T', false, 'iHWHwU.');
        Cell('WU', '', '', true, 'iH-W-H-U-.');
        Cell('WX', '', 'T', false, 'iHWHwX.');
        Cell('WX', '', '', true, 'iH-W-H-X-.');
        Cell('WW', '', 'T', false, 'iHWHwW.');
        Cell('WW', '', '', true, 'iH-W-H-W-.');
        Cell('WS', '', 'T', false, 'iHWrS.');
        Cell('WS', '', '', true, 'iH-W-rS-.');
        Cell('Ws', '', 'T', false, 'iHWr+s.');
        Cell('Ws', '', '', true, 'iH-W-r+s-.');
        Cell('Wq', '', 'T', false, 'iHWH!B');
        Cell('Wq', '', '', true, 'iH-W-H+q+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Test_2()
    begin
        Cell('So', '', 'T', false, 'irSH!B');
        Cell('So', '', '', true, 'irS+H+oi+.');
        Cell('SU', '', 'T', false, 'irSH!B');
        Cell('SU', '', '', true, 'irS+H+U+.');
        Cell('SX', '', 'T', false, 'irSHwX.');
        Cell('SX', '', '', true, 'irS+H-X-.');
        Cell('SW', '', 'T', false, 'irSHwW.');
        Cell('SW', '', '', true, 'irS+H-W-.');
        Cell('SS', '', 'T', false, 'irS!R');
        Cell('SS', '', '', true, 'irS+!R+');
        Cell('Ss', '', 'T', false, 'irS-s.');
        Cell('Ss', '', '', true, 'irS+-s+.');
        Cell('Sq', '', 'T', false, 'irSH!B');
        Cell('Sq', '', '', true, 'irS+H+q+.');
        Cell('qo', '', 'T', false, 'iHqH!B');
        Cell('qo', '', '', true, 'iH+q+H+oi+.');
        Cell('qU', '', 'T', false, 'iHqH!B');
        Cell('qU', '', '', true, 'iH+q+H+U+.');
        Cell('qX', '', 'T', false, 'iHqHwX.');
        Cell('qX', '', '', true, 'iH+q+H-X-.');
        Cell('qW', '', 'T', false, 'iHqHwW.');
        Cell('qW', '', '', true, 'iH+q+H-W-.');
        Cell('qS', '', 'T', false, 'iHqrS.');
        Cell('qS', '', '', true, 'iH+q+rS+.');
        Cell('qs', '', 'T', false, 'iHqr+s.');
        Cell('qs', '', '', true, 'iH+q+r+s+.');
        Cell('qq', '', 'T', false, 'iHqH!B');
        Cell('qq', '', '', true, 'iH+q+H+q+.');
        Cell('oo', '', 'T', false, 'iHoiH!B');
        Cell('oo', '', '', true, 'iH+oi+H+oi+.');
        Cell('oU', '', 'T', false, 'iHoiH!B');
        Cell('oU', '', '', true, 'iH+oi+H+U+.');
        Cell('oX', '', 'T', false, 'iHoiHwX.');
        Cell('oX', '', '', true, 'iH+oi+H-X-.');
        Cell('oW', '', 'T', false, 'iHoiHwW.');
        Cell('oW', '', '', true, 'iH+oi+H-W-.');
        Cell('oS', '', 'T', false, 'iHoirS.');
        Cell('oS', '', '', true, 'iH+oi+rS+.');
        Cell('os', '', 'T', false, 'iHoir+s.');
        Cell('os', '', '', true, 'iH+oi+r+s+.');
        Cell('oq', '', 'T', false, 'iHoiH!B');
        Cell('oq', '', '', true, 'iH+oi+H+q+.');
        Cell('Uo', '', 'T', false, 'iHUH!B');
        Cell('Uo', '', '', true, 'iH+U+H+oi+.');
        Cell('UU', '', 'T', false, 'iHUH!B');
        Cell('UU', '', '', true, 'iH+U+H+U+.');
        Cell('UX', '', 'T', false, 'iHUHwX.');
        Cell('UX', '', '', true, 'iH+U+H-X-.');
        Cell('UW', '', 'T', false, 'iHUHwW.');
        Cell('UW', '', '', true, 'iH+U+H-W-.');
        Cell('US', '', 'T', false, 'iHUrS.');
        Cell('US', '', '', true, 'iH+U+rS+.');
        Cell('Us', '', 'T', false, 'iHUr+s.');
        Cell('Us', '', '', true, 'iH+U+r+s+.');
        Cell('Uq', '', 'T', false, 'iHUH!B');
        Cell('Uq', '', '', true, 'iH+U+H+q+.');
        Cell('Co', '', 'T', false, 'CiH!B');
        Cell('Co', '', '', true, 'Ci+H+oi+.');
        Cell('CU', '', 'T', false, 'CiH!B');
        Cell('CU', '', '', true, 'Ci+H+U+.');
        Cell('CX', '', 'T', false, 'CiHwX.');
        Cell('CX', '', '', true, 'Ci+H-X-.');
        Cell('CW', '', 'T', false, 'CiHwW.');
        Cell('CW', '', '', true, 'Ci+H-W-.');
        Cell('CS', '', 'T', false, 'CirS.');
        Cell('CS', '', '', true, 'Ci+rS+.');
        Cell('Cs', '', 'T', false, 'Cir+s.');
        Cell('Cs', '', '', true, 'Ci+r+s+.');
        Cell('Cq', '', 'T', false, 'CiH!B');
        Cell('Cq', '', '', true, 'Ci+H+q+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Handed_n_1()
    begin
        Cell('n', 'o', 'H', false, 'iHH!B');
        Cell('n', 'o', '', true, 'iH+H+oi+ni+.');
        Cell('n', 'U', 'H', false, 'iHH!B');
        Cell('n', 'U', '', true, 'iH+H+U+ni+.');
        Cell('n', 'X', 'H', false, 'iHH!B');
        Cell('n', 'X', '', true, 'iH+H-X-ni+.');
        Cell('n', 'W', 'H', false, 'iHH!B');
        Cell('n', 'W', '', true, 'iH+H-W-ni+.');
        Cell('n', 'S', 'H', false, 'iHrSn.');
        Cell('n', 'S', '', true, 'iH+rS+ni+.');
        Cell('n', 's', 'H', false, 'iHr+sn.');
        Cell('n', 's', '', true, 'iH+r+s+ni+.');
        Cell('n', 'q', 'H', false, 'iHH!B');
        Cell('n', 'q', '', true, 'iH+H+q+ni+.');
        Cell('n', '1o', 'H', false, 'iH1H!B');
        Cell('n', '1o', '', true, 'iH+1+H+oi+ni+.');
        Cell('n', '1U', 'H', false, 'iH1H!B');
        Cell('n', '1U', '', true, 'iH+1+H+U+ni+.');
        Cell('n', '1X', 'H', false, 'iH1H!B');
        Cell('n', '1X', '', true, 'iH+1+H-X-ni+.');
        Cell('n', '1W', 'H', false, 'iH1H!B');
        Cell('n', '1W', '', true, 'iH+1+H-W-ni+.');
        Cell('n', '1S', 'H', false, 'iH1rSn.');
        Cell('n', '1S', '', true, 'iH+1+rS+ni+.');
        Cell('n', '1s', 'H', false, 'iH1r+sn.');
        Cell('n', '1s', '', true, 'iH+1+r+s+ni+.');
        Cell('n', '1q', 'H', false, 'iH1H!B');
        Cell('n', '1q', '', true, 'iH+1+H+q+ni+.');
        Cell('n', '0o', 'H', false, 'iH0H!B');
        Cell('n', '0o', '', true, 'iH+0-H-oi+ni+.');
        Cell('n', '0U', 'H', false, 'iH0H!B');
        Cell('n', '0U', '', true, 'iH+0-H-U-ni+.');
        Cell('n', '0X', 'H', false, 'iH0H!B');
        Cell('n', '0X', '', true, 'iH+0-H-X-ni+.');
        Cell('n', '0W', 'H', false, 'iH0H!B');
        Cell('n', '0W', '', true, 'iH+0-H-W-ni+.');
        Cell('n', '0S', 'H', false, 'iH0rSn.');
        Cell('n', '0S', '', true, 'iH+0-rS-ni+.');
        Cell('n', '0s', 'H', false, 'iH0r+sn.');
        Cell('n', '0s', '', true, 'iH+0-r+s-ni+.');
        Cell('n', '0q', 'H', false, 'iH0H!B');
        Cell('n', '0q', '', true, 'iH+0-H+q+ni+.');
        Cell('n', 'Xo', 'H', false, 'iHHXH!B');
        Cell('n', 'Xo', '', true, 'iH+H-X-H-oi+ni+.');
        Cell('n', 'XU', 'H', false, 'iHHXH!B');
        Cell('n', 'XU', '', true, 'iH+H-X-H-U-ni+.');
        Cell('n', 'XX', 'H', false, 'iHHXH!B');
        Cell('n', 'XX', '', true, 'iH+H-X-H-X-ni+.');
        Cell('n', 'XW', 'H', false, 'iHHXH!B');
        Cell('n', 'XW', '', true, 'iH+H-X-H-W-ni+.');
        Cell('n', 'XS', 'H', false, 'iHHXrSn.');
        Cell('n', 'XS', '', true, 'iH+H-X-rS-ni+.');
        Cell('n', 'Xs', 'H', false, 'iHHXr+sn.');
        Cell('n', 'Xs', '', true, 'iH+H-X-r+s-ni+.');
        Cell('n', 'Xq', 'H', false, 'iHHXH!B');
        Cell('n', 'Xq', '', true, 'iH+H-X-H+q+ni+.');
        Cell('n', 'Wo', 'H', false, 'iHHWH!B');
        Cell('n', 'Wo', '', true, 'iH+H-W-H-oi+ni+.');
        Cell('n', 'WU', 'H', false, 'iHHWH!B');
        Cell('n', 'WU', '', true, 'iH+H-W-H-U-ni+.');
        Cell('n', 'WX', 'H', false, 'iHHWH!B');
        Cell('n', 'WX', '', true, 'iH+H-W-H-X-ni+.');
        Cell('n', 'WW', 'H', false, 'iHHWH!B');
        Cell('n', 'WW', '', true, 'iH+H-W-H-W-ni+.');
        Cell('n', 'WS', 'H', false, 'iHHWrSn.');
        Cell('n', 'WS', '', true, 'iH+H-W-rS-ni+.');
        Cell('n', 'Ws', 'H', false, 'iHHWr+sn.');
        Cell('n', 'Ws', '', true, 'iH+H-W-r+s-ni+.');
        Cell('n', 'Wq', 'H', false, 'iHHWH!B');
        Cell('n', 'Wq', '', true, 'iH+H-W-H+q+ni+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Handed_n_2()
    begin
        Cell('n', 'So', 'H', false, 'iHrSH!B');
        Cell('n', 'So', '', true, 'iH+rS+H+oi+ni+.');
        Cell('n', 'SU', 'H', false, 'iHrSH!B');
        Cell('n', 'SU', '', true, 'iH+rS+H+U+ni+.');
        Cell('n', 'SX', 'H', false, 'iHrSH!B');
        Cell('n', 'SX', '', true, 'iH+rS+H-X-ni+.');
        Cell('n', 'SW', 'H', false, 'iHrSH!B');
        Cell('n', 'SW', '', true, 'iH+rS+H-W-ni+.');
        Cell('n', 'SS', 'H', false, 'iHrS!R');
        Cell('n', 'SS', '', true, 'iH+rS+!Ri+');
        Cell('n', 'Ss', 'H', false, 'iHrS-sn.');
        Cell('n', 'Ss', '', true, 'iH+rS+-s+ni+.');
        Cell('n', 'Sq', 'H', false, 'iHrSH!B');
        Cell('n', 'Sq', '', true, 'iH+rS+H+q+ni+.');
        Cell('n', 'qo', 'H', false, 'iHHqH!B');
        Cell('n', 'qo', '', true, 'iH+H+q+H+oi+ni+.');
        Cell('n', 'qU', 'H', false, 'iHHqH!B');
        Cell('n', 'qU', '', true, 'iH+H+q+H+U+ni+.');
        Cell('n', 'qX', 'H', false, 'iHHqH!B');
        Cell('n', 'qX', '', true, 'iH+H+q+H-X-ni+.');
        Cell('n', 'qW', 'H', false, 'iHHqH!B');
        Cell('n', 'qW', '', true, 'iH+H+q+H-W-ni+.');
        Cell('n', 'qS', 'H', false, 'iHHqrSn.');
        Cell('n', 'qS', '', true, 'iH+H+q+rS+ni+.');
        Cell('n', 'qs', 'H', false, 'iHHqr+sn.');
        Cell('n', 'qs', '', true, 'iH+H+q+r+s+ni+.');
        Cell('n', 'qq', 'H', false, 'iHHqH!B');
        Cell('n', 'qq', '', true, 'iH+H+q+H+q+ni+.');
        Cell('n', 'oo', 'H', false, 'iHHoiH!B');
        Cell('n', 'oo', '', true, 'iH+H+oi+H+oi+ni+.');
        Cell('n', 'oU', 'H', false, 'iHHoiH!B');
        Cell('n', 'oU', '', true, 'iH+H+oi+H+U+ni+.');
        Cell('n', 'oX', 'H', false, 'iHHoiH!B');
        Cell('n', 'oX', '', true, 'iH+H+oi+H-X-ni+.');
        Cell('n', 'oW', 'H', false, 'iHHoiH!B');
        Cell('n', 'oW', '', true, 'iH+H+oi+H-W-ni+.');
        Cell('n', 'oS', 'H', false, 'iHHoirSn.');
        Cell('n', 'oS', '', true, 'iH+H+oi+rS+ni+.');
        Cell('n', 'os', 'H', false, 'iHHoir+sn.');
        Cell('n', 'os', '', true, 'iH+H+oi+r+s+ni+.');
        Cell('n', 'oq', 'H', false, 'iHHoiH!B');
        Cell('n', 'oq', '', true, 'iH+H+oi+H+q+ni+.');
        Cell('n', 'Uo', 'H', false, 'iHHUH!B');
        Cell('n', 'Uo', '', true, 'iH+H+U+H+oi+ni+.');
        Cell('n', 'UU', 'H', false, 'iHHUH!B');
        Cell('n', 'UU', '', true, 'iH+H+U+H+U+ni+.');
        Cell('n', 'UX', 'H', false, 'iHHUH!B');
        Cell('n', 'UX', '', true, 'iH+H+U+H-X-ni+.');
        Cell('n', 'UW', 'H', false, 'iHHUH!B');
        Cell('n', 'UW', '', true, 'iH+H+U+H-W-ni+.');
        Cell('n', 'US', 'H', false, 'iHHUrSn.');
        Cell('n', 'US', '', true, 'iH+H+U+rS+ni+.');
        Cell('n', 'Us', 'H', false, 'iHHUr+sn.');
        Cell('n', 'Us', '', true, 'iH+H+U+r+s+ni+.');
        Cell('n', 'Uq', 'H', false, 'iHHUH!B');
        Cell('n', 'Uq', '', true, 'iH+H+U+H+q+ni+.');
        Cell('n', 'Co', 'H', false, 'iHCiH!B');
        Cell('n', 'Co', '', true, 'iH+Ci+H+oi+ni+.');
        Cell('n', 'CU', 'H', false, 'iHCiH!B');
        Cell('n', 'CU', '', true, 'iH+Ci+H+U+ni+.');
        Cell('n', 'CX', 'H', false, 'iHCiH!B');
        Cell('n', 'CX', '', true, 'iH+Ci+H-X-ni+.');
        Cell('n', 'CW', 'H', false, 'iHCiH!B');
        Cell('n', 'CW', '', true, 'iH+Ci+H-W-ni+.');
        Cell('n', 'CS', 'H', false, 'iHCirSn.');
        Cell('n', 'CS', '', true, 'iH+Ci+rS+ni+.');
        Cell('n', 'Cs', 'H', false, 'iHCir+sn.');
        Cell('n', 'Cs', '', true, 'iH+Ci+r+s+ni+.');
        Cell('n', 'Cq', 'H', false, 'iHCiH!B');
        Cell('n', 'Cq', '', true, 'iH+Ci+H+q+ni+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Second_n_1()
    begin
        Cell('n', '>o', 'H', false, 'iHiH!B');
        Cell('n', '>o', '', true, 'iH+iH+oi+ni+.');
        Cell('n', '>U', 'H', false, 'iHiH!B');
        Cell('n', '>U', '', true, 'iH+iH+U+ni+.');
        Cell('n', '>X', 'H', false, 'iHiH!B');
        Cell('n', '>X', '', true, 'iH+iH-X-ni+.');
        Cell('n', '>W', 'H', false, 'iHiH!B');
        Cell('n', '>W', '', true, 'iH+iH-W-ni+.');
        Cell('n', '>S', 'H', false, 'iHirSn.');
        Cell('n', '>S', '', true, 'iH+irS+ni+.');
        Cell('n', '>s', 'H', false, 'iHir+sn.');
        Cell('n', '>s', '', true, 'iH+ir+s+ni+.');
        Cell('n', '>q', 'H', false, 'iHiH!B');
        Cell('n', '>q', '', true, 'iH+iH+q+ni+.');
        Cell('n', '>1o', 'H', false, 'iHi1H!B');
        Cell('n', '>1o', '', true, 'iH+i1+H+oi+ni+.');
        Cell('n', '>1U', 'H', false, 'iHi1H!B');
        Cell('n', '>1U', '', true, 'iH+i1+H+U+ni+.');
        Cell('n', '>1X', 'H', false, 'iHi1H!B');
        Cell('n', '>1X', '', true, 'iH+i1+H-X-ni+.');
        Cell('n', '>1W', 'H', false, 'iHi1H!B');
        Cell('n', '>1W', '', true, 'iH+i1+H-W-ni+.');
        Cell('n', '>1S', 'H', false, 'iHi1rSn.');
        Cell('n', '>1S', '', true, 'iH+i1+rS+ni+.');
        Cell('n', '>1s', 'H', false, 'iHi1r+sn.');
        Cell('n', '>1s', '', true, 'iH+i1+r+s+ni+.');
        Cell('n', '>1q', 'H', false, 'iHi1H!B');
        Cell('n', '>1q', '', true, 'iH+i1+H+q+ni+.');
        Cell('n', '>0o', 'H', false, 'iHi0H!B');
        Cell('n', '>0o', '', true, 'iH+i0-H-oi+ni+.');
        Cell('n', '>0U', 'H', false, 'iHi0H!B');
        Cell('n', '>0U', '', true, 'iH+i0-H-U-ni+.');
        Cell('n', '>0X', 'H', false, 'iHi0H!B');
        Cell('n', '>0X', '', true, 'iH+i0-H-X-ni+.');
        Cell('n', '>0W', 'H', false, 'iHi0H!B');
        Cell('n', '>0W', '', true, 'iH+i0-H-W-ni+.');
        Cell('n', '>0S', 'H', false, 'iHi0rSn.');
        Cell('n', '>0S', '', true, 'iH+i0-rS-ni+.');
        Cell('n', '>0s', 'H', false, 'iHi0r+sn.');
        Cell('n', '>0s', '', true, 'iH+i0-r+s-ni+.');
        Cell('n', '>0q', 'H', false, 'iHi0H!B');
        Cell('n', '>0q', '', true, 'iH+i0-H+q+ni+.');
        Cell('n', '>Xo', 'H', false, 'iHiHXH!B');
        Cell('n', '>Xo', '', true, 'iH+iH-X-H-oi+ni+.');
        Cell('n', '>XU', 'H', false, 'iHiHXH!B');
        Cell('n', '>XU', '', true, 'iH+iH-X-H-U-ni+.');
        Cell('n', '>XX', 'H', false, 'iHiHXH!B');
        Cell('n', '>XX', '', true, 'iH+iH-X-H-X-ni+.');
        Cell('n', '>XW', 'H', false, 'iHiHXH!B');
        Cell('n', '>XW', '', true, 'iH+iH-X-H-W-ni+.');
        Cell('n', '>XS', 'H', false, 'iHiHXrSn.');
        Cell('n', '>XS', '', true, 'iH+iH-X-rS-ni+.');
        Cell('n', '>Xs', 'H', false, 'iHiHXr+sn.');
        Cell('n', '>Xs', '', true, 'iH+iH-X-r+s-ni+.');
        Cell('n', '>Xq', 'H', false, 'iHiHXH!B');
        Cell('n', '>Xq', '', true, 'iH+iH-X-H+q+ni+.');
        Cell('n', '>Wo', 'H', false, 'iHiHWH!B');
        Cell('n', '>Wo', '', true, 'iH+iH-W-H-oi+ni+.');
        Cell('n', '>WU', 'H', false, 'iHiHWH!B');
        Cell('n', '>WU', '', true, 'iH+iH-W-H-U-ni+.');
        Cell('n', '>WX', 'H', false, 'iHiHWH!B');
        Cell('n', '>WX', '', true, 'iH+iH-W-H-X-ni+.');
        Cell('n', '>WW', 'H', false, 'iHiHWH!B');
        Cell('n', '>WW', '', true, 'iH+iH-W-H-W-ni+.');
        Cell('n', '>WS', 'H', false, 'iHiHWrSn.');
        Cell('n', '>WS', '', true, 'iH+iH-W-rS-ni+.');
        Cell('n', '>Ws', 'H', false, 'iHiHWr+sn.');
        Cell('n', '>Ws', '', true, 'iH+iH-W-r+s-ni+.');
        Cell('n', '>Wq', 'H', false, 'iHiHWH!B');
        Cell('n', '>Wq', '', true, 'iH+iH-W-H+q+ni+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Second_n_2()
    begin
        Cell('n', '>So', 'H', false, 'iHirSH!B');
        Cell('n', '>So', '', true, 'iH+irS+H+oi+ni+.');
        Cell('n', '>SU', 'H', false, 'iHirSH!B');
        Cell('n', '>SU', '', true, 'iH+irS+H+U+ni+.');
        Cell('n', '>SX', 'H', false, 'iHirSH!B');
        Cell('n', '>SX', '', true, 'iH+irS+H-X-ni+.');
        Cell('n', '>SW', 'H', false, 'iHirSH!B');
        Cell('n', '>SW', '', true, 'iH+irS+H-W-ni+.');
        Cell('n', '>SS', 'H', false, 'iHirS!R');
        Cell('n', '>SS', '', true, 'iH+irS+!Ri+');
        Cell('n', '>Ss', 'H', false, 'iHirS-sn.');
        Cell('n', '>Ss', '', true, 'iH+irS+-s+ni+.');
        Cell('n', '>Sq', 'H', false, 'iHirSH!B');
        Cell('n', '>Sq', '', true, 'iH+irS+H+q+ni+.');
        Cell('n', '>qo', 'H', false, 'iHiHqH!B');
        Cell('n', '>qo', '', true, 'iH+iH+q+H+oi+ni+.');
        Cell('n', '>qU', 'H', false, 'iHiHqH!B');
        Cell('n', '>qU', '', true, 'iH+iH+q+H+U+ni+.');
        Cell('n', '>qX', 'H', false, 'iHiHqH!B');
        Cell('n', '>qX', '', true, 'iH+iH+q+H-X-ni+.');
        Cell('n', '>qW', 'H', false, 'iHiHqH!B');
        Cell('n', '>qW', '', true, 'iH+iH+q+H-W-ni+.');
        Cell('n', '>qS', 'H', false, 'iHiHqrSn.');
        Cell('n', '>qS', '', true, 'iH+iH+q+rS+ni+.');
        Cell('n', '>qs', 'H', false, 'iHiHqr+sn.');
        Cell('n', '>qs', '', true, 'iH+iH+q+r+s+ni+.');
        Cell('n', '>qq', 'H', false, 'iHiHqH!B');
        Cell('n', '>qq', '', true, 'iH+iH+q+H+q+ni+.');
        Cell('n', '>oo', 'H', false, 'iHiHoiH!B');
        Cell('n', '>oo', '', true, 'iH+iH+oi+H+oi+ni+.');
        Cell('n', '>oU', 'H', false, 'iHiHoiH!B');
        Cell('n', '>oU', '', true, 'iH+iH+oi+H+U+ni+.');
        Cell('n', '>oX', 'H', false, 'iHiHoiH!B');
        Cell('n', '>oX', '', true, 'iH+iH+oi+H-X-ni+.');
        Cell('n', '>oW', 'H', false, 'iHiHoiH!B');
        Cell('n', '>oW', '', true, 'iH+iH+oi+H-W-ni+.');
        Cell('n', '>oS', 'H', false, 'iHiHoirSn.');
        Cell('n', '>oS', '', true, 'iH+iH+oi+rS+ni+.');
        Cell('n', '>os', 'H', false, 'iHiHoir+sn.');
        Cell('n', '>os', '', true, 'iH+iH+oi+r+s+ni+.');
        Cell('n', '>oq', 'H', false, 'iHiHoiH!B');
        Cell('n', '>oq', '', true, 'iH+iH+oi+H+q+ni+.');
        Cell('n', '>Uo', 'H', false, 'iHiHUH!B');
        Cell('n', '>Uo', '', true, 'iH+iH+U+H+oi+ni+.');
        Cell('n', '>UU', 'H', false, 'iHiHUH!B');
        Cell('n', '>UU', '', true, 'iH+iH+U+H+U+ni+.');
        Cell('n', '>UX', 'H', false, 'iHiHUH!B');
        Cell('n', '>UX', '', true, 'iH+iH+U+H-X-ni+.');
        Cell('n', '>UW', 'H', false, 'iHiHUH!B');
        Cell('n', '>UW', '', true, 'iH+iH+U+H-W-ni+.');
        Cell('n', '>US', 'H', false, 'iHiHUrSn.');
        Cell('n', '>US', '', true, 'iH+iH+U+rS+ni+.');
        Cell('n', '>Us', 'H', false, 'iHiHUr+sn.');
        Cell('n', '>Us', '', true, 'iH+iH+U+r+s+ni+.');
        Cell('n', '>Uq', 'H', false, 'iHiHUH!B');
        Cell('n', '>Uq', '', true, 'iH+iH+U+H+q+ni+.');
        Cell('n', '>Co', 'H', false, 'iHCiH!B');
        Cell('n', '>Co', '', true, 'iH+Ci+H+oi+ni+.');
        Cell('n', '>CU', 'H', false, 'iHCiH!B');
        Cell('n', '>CU', '', true, 'iH+Ci+H+U+ni+.');
        Cell('n', '>CX', 'H', false, 'iHCiH!B');
        Cell('n', '>CX', '', true, 'iH+Ci+H-X-ni+.');
        Cell('n', '>CW', 'H', false, 'iHCiH!B');
        Cell('n', '>CW', '', true, 'iH+Ci+H-W-ni+.');
        Cell('n', '>CS', 'H', false, 'iHCirSn.');
        Cell('n', '>CS', '', true, 'iH+Ci+rS+ni+.');
        Cell('n', '>Cs', 'H', false, 'iHCir+sn.');
        Cell('n', '>Cs', '', true, 'iH+Ci+r+s+ni+.');
        Cell('n', '>Cq', 'H', false, 'iHCiH!B');
        Cell('n', '>Cq', '', true, 'iH+Ci+H+q+ni+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Handed_f_1()
    begin
        Cell('f', 'o', 'H', false, 'iHHwof.');
        Cell('f', 'o', '', true, 'iH-H-oi+fi+.');
        Cell('f', 'U', 'H', false, 'iHHwUf.');
        Cell('f', 'U', '', true, 'iH-H-U-fi+.');
        Cell('f', 'X', 'H', false, 'iHHwXf.');
        Cell('f', 'X', '', true, 'iH-H-X-fi+.');
        Cell('f', 'W', 'H', false, 'iHHwWf.');
        Cell('f', 'W', '', true, 'iH-H-W-fi+.');
        Cell('f', 'S', 'H', false, 'iHrSf.');
        Cell('f', 'S', '', true, 'iH-rS-fi+.');
        Cell('f', 's', 'H', false, 'iHr+sf.');
        Cell('f', 's', '', true, 'iH-r+s-fi+.');
        Cell('f', 'q', 'H', false, 'iHH!B');
        Cell('f', 'q', '', true, 'iH-H+q+fi+.');
        Cell('f', '1o', 'H', false, 'iH1H!B');
        Cell('f', '1o', '', true, 'iH-1+H+oi+fi+.');
        Cell('f', '1U', 'H', false, 'iH1H!B');
        Cell('f', '1U', '', true, 'iH-1+H+U+fi+.');
        Cell('f', '1X', 'H', false, 'iH1HwXf.');
        Cell('f', '1X', '', true, 'iH-1+H-X-fi+.');
        Cell('f', '1W', 'H', false, 'iH1HwWf.');
        Cell('f', '1W', '', true, 'iH-1+H-W-fi+.');
        Cell('f', '1S', 'H', false, 'iH1rSf.');
        Cell('f', '1S', '', true, 'iH-1+rS+fi+.');
        Cell('f', '1s', 'H', false, 'iH1r+sf.');
        Cell('f', '1s', '', true, 'iH-1+r+s+fi+.');
        Cell('f', '1q', 'H', false, 'iH1H!B');
        Cell('f', '1q', '', true, 'iH-1+H+q+fi+.');
        Cell('f', '0o', 'H', false, 'iH0Hwof.');
        Cell('f', '0o', '', true, 'iH-0-H-oi+fi+.');
        Cell('f', '0U', 'H', false, 'iH0HwUf.');
        Cell('f', '0U', '', true, 'iH-0-H-U-fi+.');
        Cell('f', '0X', 'H', false, 'iH0HwXf.');
        Cell('f', '0X', '', true, 'iH-0-H-X-fi+.');
        Cell('f', '0W', 'H', false, 'iH0HwWf.');
        Cell('f', '0W', '', true, 'iH-0-H-W-fi+.');
        Cell('f', '0S', 'H', false, 'iH0rSf.');
        Cell('f', '0S', '', true, 'iH-0-rS-fi+.');
        Cell('f', '0s', 'H', false, 'iH0r+sf.');
        Cell('f', '0s', '', true, 'iH-0-r+s-fi+.');
        Cell('f', '0q', 'H', false, 'iH0H!B');
        Cell('f', '0q', '', true, 'iH-0-H+q+fi+.');
        Cell('f', 'Xo', 'H', false, 'iHHXHwof.');
        Cell('f', 'Xo', '', true, 'iH-H-X-H-oi+fi+.');
        Cell('f', 'XU', 'H', false, 'iHHXHwUf.');
        Cell('f', 'XU', '', true, 'iH-H-X-H-U-fi+.');
        Cell('f', 'XX', 'H', false, 'iHHXHwXf.');
        Cell('f', 'XX', '', true, 'iH-H-X-H-X-fi+.');
        Cell('f', 'XW', 'H', false, 'iHHXHwWf.');
        Cell('f', 'XW', '', true, 'iH-H-X-H-W-fi+.');
        Cell('f', 'XS', 'H', false, 'iHHXrSf.');
        Cell('f', 'XS', '', true, 'iH-H-X-rS-fi+.');
        Cell('f', 'Xs', 'H', false, 'iHHXr+sf.');
        Cell('f', 'Xs', '', true, 'iH-H-X-r+s-fi+.');
        Cell('f', 'Xq', 'H', false, 'iHHXH!B');
        Cell('f', 'Xq', '', true, 'iH-H-X-H+q+fi+.');
        Cell('f', 'Wo', 'H', false, 'iHHWHwof.');
        Cell('f', 'Wo', '', true, 'iH-H-W-H-oi+fi+.');
        Cell('f', 'WU', 'H', false, 'iHHWHwUf.');
        Cell('f', 'WU', '', true, 'iH-H-W-H-U-fi+.');
        Cell('f', 'WX', 'H', false, 'iHHWHwXf.');
        Cell('f', 'WX', '', true, 'iH-H-W-H-X-fi+.');
        Cell('f', 'WW', 'H', false, 'iHHWHwWf.');
        Cell('f', 'WW', '', true, 'iH-H-W-H-W-fi+.');
        Cell('f', 'WS', 'H', false, 'iHHWrSf.');
        Cell('f', 'WS', '', true, 'iH-H-W-rS-fi+.');
        Cell('f', 'Ws', 'H', false, 'iHHWr+sf.');
        Cell('f', 'Ws', '', true, 'iH-H-W-r+s-fi+.');
        Cell('f', 'Wq', 'H', false, 'iHHWH!B');
        Cell('f', 'Wq', '', true, 'iH-H-W-H+q+fi+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Handed_f_2()
    begin
        Cell('f', 'So', 'H', false, 'iHrSHwof.');
        Cell('f', 'So', '', true, 'iH-rS-H-oi+fi+.');
        Cell('f', 'SU', 'H', false, 'iHrSHwUf.');
        Cell('f', 'SU', '', true, 'iH-rS-H-U-fi+.');
        Cell('f', 'SX', 'H', false, 'iHrSHwXf.');
        Cell('f', 'SX', '', true, 'iH-rS-H-X-fi+.');
        Cell('f', 'SW', 'H', false, 'iHrSHwWf.');
        Cell('f', 'SW', '', true, 'iH-rS-H-W-fi+.');
        Cell('f', 'SS', 'H', false, 'iHrS!R');
        Cell('f', 'SS', '', true, 'iH-rS-!Ri+');
        Cell('f', 'Ss', 'H', false, 'iHrS-sf.');
        Cell('f', 'Ss', '', true, 'iH-rS--s-fi+.');
        Cell('f', 'Sq', 'H', false, 'iHrSH!B');
        Cell('f', 'Sq', '', true, 'iH-rS-H+q+fi+.');
        Cell('f', 'qo', 'H', false, 'iHHqH!B');
        Cell('f', 'qo', '', true, 'iH-H+q+H+oi+fi+.');
        Cell('f', 'qU', 'H', false, 'iHHqH!B');
        Cell('f', 'qU', '', true, 'iH-H+q+H+U+fi+.');
        Cell('f', 'qX', 'H', false, 'iHHqHwXf.');
        Cell('f', 'qX', '', true, 'iH-H+q+H-X-fi+.');
        Cell('f', 'qW', 'H', false, 'iHHqHwWf.');
        Cell('f', 'qW', '', true, 'iH-H+q+H-W-fi+.');
        Cell('f', 'qS', 'H', false, 'iHHqrSf.');
        Cell('f', 'qS', '', true, 'iH-H+q+rS+fi+.');
        Cell('f', 'qs', 'H', false, 'iHHqr+sf.');
        Cell('f', 'qs', '', true, 'iH-H+q+r+s+fi+.');
        Cell('f', 'qq', 'H', false, 'iHHqH!B');
        Cell('f', 'qq', '', true, 'iH-H+q+H+q+fi+.');
        Cell('f', 'oo', 'H', false, 'iHHoiH!B');
        Cell('f', 'oo', '', true, 'iH-H-oi+H+oi+fi+.');
        Cell('f', 'oU', 'H', false, 'iHHoiH!B');
        Cell('f', 'oU', '', true, 'iH-H-oi+H+U+fi+.');
        Cell('f', 'oX', 'H', false, 'iHHoiHwXf.');
        Cell('f', 'oX', '', true, 'iH-H-oi+H-X-fi+.');
        Cell('f', 'oW', 'H', false, 'iHHoiHwWf.');
        Cell('f', 'oW', '', true, 'iH-H-oi+H-W-fi+.');
        Cell('f', 'oS', 'H', false, 'iHHoirSf.');
        Cell('f', 'oS', '', true, 'iH-H-oi+rS+fi+.');
        Cell('f', 'os', 'H', false, 'iHHoir+sf.');
        Cell('f', 'os', '', true, 'iH-H-oi+r+s+fi+.');
        Cell('f', 'oq', 'H', false, 'iHHoiH!B');
        Cell('f', 'oq', '', true, 'iH-H-oi+H+q+fi+.');
        Cell('f', 'Uo', 'H', false, 'iHHUHwof.');
        Cell('f', 'Uo', '', true, 'iH-H-U-H-oi+fi+.');
        Cell('f', 'UU', 'H', false, 'iHHUHwUf.');
        Cell('f', 'UU', '', true, 'iH-H-U-H-U-fi+.');
        Cell('f', 'UX', 'H', false, 'iHHUHwXf.');
        Cell('f', 'UX', '', true, 'iH-H-U-H-X-fi+.');
        Cell('f', 'UW', 'H', false, 'iHHUHwWf.');
        Cell('f', 'UW', '', true, 'iH-H-U-H-W-fi+.');
        Cell('f', 'US', 'H', false, 'iHHUrSf.');
        Cell('f', 'US', '', true, 'iH-H-U-rS-fi+.');
        Cell('f', 'Us', 'H', false, 'iHHUr+sf.');
        Cell('f', 'Us', '', true, 'iH-H-U-r+s-fi+.');
        Cell('f', 'Uq', 'H', false, 'iHHUH!B');
        Cell('f', 'Uq', '', true, 'iH-H-U-H+q+fi+.');
        Cell('f', 'Co', 'H', false, 'iHCiH!B');
        Cell('f', 'Co', '', true, 'iH-Ci+H+oi+fi+.');
        Cell('f', 'CU', 'H', false, 'iHCiH!B');
        Cell('f', 'CU', '', true, 'iH-Ci+H+U+fi+.');
        Cell('f', 'CX', 'H', false, 'iHCiHwXf.');
        Cell('f', 'CX', '', true, 'iH-Ci+H-X-fi+.');
        Cell('f', 'CW', 'H', false, 'iHCiHwWf.');
        Cell('f', 'CW', '', true, 'iH-Ci+H-W-fi+.');
        Cell('f', 'CS', 'H', false, 'iHCirSf.');
        Cell('f', 'CS', '', true, 'iH-Ci+rS+fi+.');
        Cell('f', 'Cs', 'H', false, 'iHCir+sf.');
        Cell('f', 'Cs', '', true, 'iH-Ci+r+s+fi+.');
        Cell('f', 'Cq', 'H', false, 'iHCiH!B');
        Cell('f', 'Cq', '', true, 'iH-Ci+H+q+fi+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Second_f_1()
    begin
        Cell('f', '>o', 'H', false, 'iHiH!B');
        Cell('f', '>o', '', true, 'iH-iH+oi+fi+.');
        Cell('f', '>U', 'H', false, 'iHiH!B');
        Cell('f', '>U', '', true, 'iH-iH+U+fi+.');
        Cell('f', '>X', 'H', false, 'iHiHwXf.');
        Cell('f', '>X', '', true, 'iH-iH-X-fi+.');
        Cell('f', '>W', 'H', false, 'iHiHwWf.');
        Cell('f', '>W', '', true, 'iH-iH-W-fi+.');
        Cell('f', '>S', 'H', false, 'iHirSf.');
        Cell('f', '>S', '', true, 'iH-irS+fi+.');
        Cell('f', '>s', 'H', false, 'iHir+sf.');
        Cell('f', '>s', '', true, 'iH-ir+s+fi+.');
        Cell('f', '>q', 'H', false, 'iHiH!B');
        Cell('f', '>q', '', true, 'iH-iH+q+fi+.');
        Cell('f', '>1o', 'H', false, 'iHi1H!B');
        Cell('f', '>1o', '', true, 'iH-i1+H+oi+fi+.');
        Cell('f', '>1U', 'H', false, 'iHi1H!B');
        Cell('f', '>1U', '', true, 'iH-i1+H+U+fi+.');
        Cell('f', '>1X', 'H', false, 'iHi1HwXf.');
        Cell('f', '>1X', '', true, 'iH-i1+H-X-fi+.');
        Cell('f', '>1W', 'H', false, 'iHi1HwWf.');
        Cell('f', '>1W', '', true, 'iH-i1+H-W-fi+.');
        Cell('f', '>1S', 'H', false, 'iHi1rSf.');
        Cell('f', '>1S', '', true, 'iH-i1+rS+fi+.');
        Cell('f', '>1s', 'H', false, 'iHi1r+sf.');
        Cell('f', '>1s', '', true, 'iH-i1+r+s+fi+.');
        Cell('f', '>1q', 'H', false, 'iHi1H!B');
        Cell('f', '>1q', '', true, 'iH-i1+H+q+fi+.');
        Cell('f', '>0o', 'H', false, 'iHi0Hwof.');
        Cell('f', '>0o', '', true, 'iH-i0-H-oi+fi+.');
        Cell('f', '>0U', 'H', false, 'iHi0HwUf.');
        Cell('f', '>0U', '', true, 'iH-i0-H-U-fi+.');
        Cell('f', '>0X', 'H', false, 'iHi0HwXf.');
        Cell('f', '>0X', '', true, 'iH-i0-H-X-fi+.');
        Cell('f', '>0W', 'H', false, 'iHi0HwWf.');
        Cell('f', '>0W', '', true, 'iH-i0-H-W-fi+.');
        Cell('f', '>0S', 'H', false, 'iHi0rSf.');
        Cell('f', '>0S', '', true, 'iH-i0-rS-fi+.');
        Cell('f', '>0s', 'H', false, 'iHi0r+sf.');
        Cell('f', '>0s', '', true, 'iH-i0-r+s-fi+.');
        Cell('f', '>0q', 'H', false, 'iHi0H!B');
        Cell('f', '>0q', '', true, 'iH-i0-H+q+fi+.');
        Cell('f', '>Xo', 'H', false, 'iHiHXHwof.');
        Cell('f', '>Xo', '', true, 'iH-iH-X-H-oi+fi+.');
        Cell('f', '>XU', 'H', false, 'iHiHXHwUf.');
        Cell('f', '>XU', '', true, 'iH-iH-X-H-U-fi+.');
        Cell('f', '>XX', 'H', false, 'iHiHXHwXf.');
        Cell('f', '>XX', '', true, 'iH-iH-X-H-X-fi+.');
        Cell('f', '>XW', 'H', false, 'iHiHXHwWf.');
        Cell('f', '>XW', '', true, 'iH-iH-X-H-W-fi+.');
        Cell('f', '>XS', 'H', false, 'iHiHXrSf.');
        Cell('f', '>XS', '', true, 'iH-iH-X-rS-fi+.');
        Cell('f', '>Xs', 'H', false, 'iHiHXr+sf.');
        Cell('f', '>Xs', '', true, 'iH-iH-X-r+s-fi+.');
        Cell('f', '>Xq', 'H', false, 'iHiHXH!B');
        Cell('f', '>Xq', '', true, 'iH-iH-X-H+q+fi+.');
        Cell('f', '>Wo', 'H', false, 'iHiHWHwof.');
        Cell('f', '>Wo', '', true, 'iH-iH-W-H-oi+fi+.');
        Cell('f', '>WU', 'H', false, 'iHiHWHwUf.');
        Cell('f', '>WU', '', true, 'iH-iH-W-H-U-fi+.');
        Cell('f', '>WX', 'H', false, 'iHiHWHwXf.');
        Cell('f', '>WX', '', true, 'iH-iH-W-H-X-fi+.');
        Cell('f', '>WW', 'H', false, 'iHiHWHwWf.');
        Cell('f', '>WW', '', true, 'iH-iH-W-H-W-fi+.');
        Cell('f', '>WS', 'H', false, 'iHiHWrSf.');
        Cell('f', '>WS', '', true, 'iH-iH-W-rS-fi+.');
        Cell('f', '>Ws', 'H', false, 'iHiHWr+sf.');
        Cell('f', '>Ws', '', true, 'iH-iH-W-r+s-fi+.');
        Cell('f', '>Wq', 'H', false, 'iHiHWH!B');
        Cell('f', '>Wq', '', true, 'iH-iH-W-H+q+fi+.');
        Check();
    end;

    [Test]
    [HandlerFunctions('Handler')]
    procedure Second_f_2()
    begin
        Cell('f', '>So', 'H', false, 'iHirSH!B');
        Cell('f', '>So', '', true, 'iH-irS+H+oi+fi+.');
        Cell('f', '>SU', 'H', false, 'iHirSH!B');
        Cell('f', '>SU', '', true, 'iH-irS+H+U+fi+.');
        Cell('f', '>SX', 'H', false, 'iHirSHwXf.');
        Cell('f', '>SX', '', true, 'iH-irS+H-X-fi+.');
        Cell('f', '>SW', 'H', false, 'iHirSHwWf.');
        Cell('f', '>SW', '', true, 'iH-irS+H-W-fi+.');
        Cell('f', '>SS', 'H', false, 'iHirS!R');
        Cell('f', '>SS', '', true, 'iH-irS+!Ri+');
        Cell('f', '>Ss', 'H', false, 'iHirS-sf.');
        Cell('f', '>Ss', '', true, 'iH-irS+-s+fi+.');
        Cell('f', '>Sq', 'H', false, 'iHirSH!B');
        Cell('f', '>Sq', '', true, 'iH-irS+H+q+fi+.');
        Cell('f', '>qo', 'H', false, 'iHiHqH!B');
        Cell('f', '>qo', '', true, 'iH-iH+q+H+oi+fi+.');
        Cell('f', '>qU', 'H', false, 'iHiHqH!B');
        Cell('f', '>qU', '', true, 'iH-iH+q+H+U+fi+.');
        Cell('f', '>qX', 'H', false, 'iHiHqHwXf.');
        Cell('f', '>qX', '', true, 'iH-iH+q+H-X-fi+.');
        Cell('f', '>qW', 'H', false, 'iHiHqHwWf.');
        Cell('f', '>qW', '', true, 'iH-iH+q+H-W-fi+.');
        Cell('f', '>qS', 'H', false, 'iHiHqrSf.');
        Cell('f', '>qS', '', true, 'iH-iH+q+rS+fi+.');
        Cell('f', '>qs', 'H', false, 'iHiHqr+sf.');
        Cell('f', '>qs', '', true, 'iH-iH+q+r+s+fi+.');
        Cell('f', '>qq', 'H', false, 'iHiHqH!B');
        Cell('f', '>qq', '', true, 'iH-iH+q+H+q+fi+.');
        Cell('f', '>oo', 'H', false, 'iHiHoiH!B');
        Cell('f', '>oo', '', true, 'iH-iH+oi+H+oi+fi+.');
        Cell('f', '>oU', 'H', false, 'iHiHoiH!B');
        Cell('f', '>oU', '', true, 'iH-iH+oi+H+U+fi+.');
        Cell('f', '>oX', 'H', false, 'iHiHoiHwXf.');
        Cell('f', '>oX', '', true, 'iH-iH+oi+H-X-fi+.');
        Cell('f', '>oW', 'H', false, 'iHiHoiHwWf.');
        Cell('f', '>oW', '', true, 'iH-iH+oi+H-W-fi+.');
        Cell('f', '>oS', 'H', false, 'iHiHoirSf.');
        Cell('f', '>oS', '', true, 'iH-iH+oi+rS+fi+.');
        Cell('f', '>os', 'H', false, 'iHiHoir+sf.');
        Cell('f', '>os', '', true, 'iH-iH+oi+r+s+fi+.');
        Cell('f', '>oq', 'H', false, 'iHiHoiH!B');
        Cell('f', '>oq', '', true, 'iH-iH+oi+H+q+fi+.');
        Cell('f', '>Uo', 'H', false, 'iHiHUH!B');
        Cell('f', '>Uo', '', true, 'iH-iH+U+H+oi+fi+.');
        Cell('f', '>UU', 'H', false, 'iHiHUH!B');
        Cell('f', '>UU', '', true, 'iH-iH+U+H+U+fi+.');
        Cell('f', '>UX', 'H', false, 'iHiHUHwXf.');
        Cell('f', '>UX', '', true, 'iH-iH+U+H-X-fi+.');
        Cell('f', '>UW', 'H', false, 'iHiHUHwWf.');
        Cell('f', '>UW', '', true, 'iH-iH+U+H-W-fi+.');
        Cell('f', '>US', 'H', false, 'iHiHUrSf.');
        Cell('f', '>US', '', true, 'iH-iH+U+rS+fi+.');
        Cell('f', '>Us', 'H', false, 'iHiHUr+sf.');
        Cell('f', '>Us', '', true, 'iH-iH+U+r+s+fi+.');
        Cell('f', '>Uq', 'H', false, 'iHiHUH!B');
        Cell('f', '>Uq', '', true, 'iH-iH+U+H+q+fi+.');
        Cell('f', '>Co', 'H', false, 'iHCiH!B');
        Cell('f', '>Co', '', true, 'iH-Ci+H+oi+fi+.');
        Cell('f', '>CU', 'H', false, 'iHCiH!B');
        Cell('f', '>CU', '', true, 'iH-Ci+H+U+fi+.');
        Cell('f', '>CX', 'H', false, 'iHCiHwXf.');
        Cell('f', '>CX', '', true, 'iH-Ci+H-X-fi+.');
        Cell('f', '>CW', 'H', false, 'iHCiHwWf.');
        Cell('f', '>CW', '', true, 'iH-Ci+H-W-fi+.');
        Cell('f', '>CS', 'H', false, 'iHCirSf.');
        Cell('f', '>CS', '', true, 'iH-Ci+rS+fi+.');
        Cell('f', '>Cs', 'H', false, 'iHCir+sf.');
        Cell('f', '>Cs', '', true, 'iH-Ci+r+s+fi+.');
        Cell('f', '>Cq', 'H', false, 'iHCiH!B');
        Cell('f', '>Cq', '', true, 'iH-Ci+H+q+fi+.');
        Check();
    end;

    local procedure Cell(TestPlan: Text; HandlerPlan: Text; Arm: Text; Getter: Boolean; Expected: Text)
    var
        V: Report "RST Bare";
        Row: Record "RST Row";
        Target: Record "RST Target" temporary;
        OutStr: OutStream;
        Step: Text[1];
        I: Integer;
        Got: Text;
    begin
        Row.DeleteAll();
        Row.Id := 1;
        Row.Insert();
        Commit();
        Target.Data.CreateOutStream(OutStr);
        Log.Set(HandlerPlan, Arm, Getter);
        I := 1;
        repeat
            asserterror
            begin
                while I <= StrLen(TestPlan) do begin
                    Step := CopyStr(TestPlan, I, 1);
                    I += 1;
                    if I > StrLen(TestPlan) then
                        Log.LastStep('T');
                    case Step of
                        '1': V.UseRequestPage(true);
                        '0': V.UseRequestPage(false);
                        'X': V.Execute('');
                        'W': V.Print('');
                        'S': V.SaveAs('', ReportFormat::Xml, OutStr);
                        's': Log.Flag(V.SaveAs('', ReportFormat::Xml, OutStr));
                        'q': Log.Add(V.RunRequestPage());
                        'o': V.Run();
                        'U': V.RunModal();
                        'C': Clear(V);
                        'n': Report.RunModal(Report::"RST Bare");
                        'f': Report.RunModal(Report::"RST Bare", false, false);
                        't': Report.RunModal(Report::"RST Bare", true, false);
                        'r': Report.Run(Report::"RST Bare");
                        'g': Report.Run(Report::"RST Bare", false, false);
                        'Q': Log.Add(Report.RunRequestPage(Report::"RST Bare"));
                    end;
                    Log.Add(Step);
                    if Log.Getter() then
                        Log.Flag(V.UseRequestPage());
                end;
                Error('end');
            end;
            Log.Ended();
            if Getter and (GetLastErrorText() <> 'end') then
                Log.Flag(V.UseRequestPage());
        until I > StrLen(TestPlan);
        Got := Log.Take();
        if Got = Expected then
            Every.Append('|=')
        else begin
            Every.Append('|' + Got);
            Bad := true;
        end;
    end;

    local procedure Check()
    var
        Cells: Text;
        Failed: Boolean;
    begin
        Log.SetQuiet();
        Report.RunModal(Report::"RST Bare");
        Cells := Every.ToText();
        Failed := Bad;
        Every.Clear();
        Bad := false;
        if Failed then
            Error('%1', 'cells ' + Cells);
    end;

    [ReportHandler]
    procedure Handler(var Rep: Report "RST Bare")
    var
        Mine: Report "RST Bare";
        Row: Record "RST Row";
        Target: Record "RST Target" temporary;
        OutStr: OutStream;
        Plan: Text;
        Step: Text[1];
        I: Integer;
        N: Integer;
        OnMine: Boolean;
    begin
        if Log.Quiet() then
            exit;
        N := Log.NextCall();
        Log.Add('H');
        if Log.Getter() then
            Log.Flag(Rep.UseRequestPage());
        Plan := Log.GetPlan();
        if (N > 1) or (Plan = '') then begin
            if Log.Armed() then begin
                Row.Id := 100 + N;
                Row.Insert();
                Log.Add('w');
            end;
            exit;
        end;
        Target.Data.CreateOutStream(OutStr);
        for I := 1 to StrLen(Plan) do begin
            Step := CopyStr(Plan, I, 1);
            if I = StrLen(Plan) then
                Log.LastStep('H');
            if Step = '>' then
                OnMine := true
            else
                if OnMine then begin
                    case Step of
                        '1': Mine.UseRequestPage(true);
                        '0': Mine.UseRequestPage(false);
                        'X': Mine.Execute('');
                        'W': Mine.Print('');
                        'S': Mine.SaveAs('', ReportFormat::Xml, OutStr);
                        's': Log.Flag(Mine.SaveAs('', ReportFormat::Xml, OutStr));
                        'q': Log.Add(Mine.RunRequestPage());
                        'o': Mine.Run();
                        'U': Mine.RunModal();
                        'C': Clear(Mine);
                        'n': Report.RunModal(Report::"RST Bare");
                        'f': Report.RunModal(Report::"RST Bare", false, false);
                        't': Report.RunModal(Report::"RST Bare", true, false);
                        'r': Report.Run(Report::"RST Bare");
                        'g': Report.Run(Report::"RST Bare", false, false);
                        'Q': Log.Add(Report.RunRequestPage(Report::"RST Bare"));
                    end;
                    Log.Add(Step);
                    if Log.Getter() then
                        Log.Flag(Mine.UseRequestPage());
                end else begin
                    case Step of
                        '1': Rep.UseRequestPage(true);
                        '0': Rep.UseRequestPage(false);
                        'X': Rep.Execute('');
                        'W': Rep.Print('');
                        'S': Rep.SaveAs('', ReportFormat::Xml, OutStr);
                        's': Log.Flag(Rep.SaveAs('', ReportFormat::Xml, OutStr));
                        'q': Log.Add(Rep.RunRequestPage());
                        'o': Rep.Run();
                        'U': Rep.RunModal();
                        'C': Clear(Rep);
                        'n': Report.RunModal(Report::"RST Bare");
                        'f': Report.RunModal(Report::"RST Bare", false, false);
                        't': Report.RunModal(Report::"RST Bare", true, false);
                        'r': Report.Run(Report::"RST Bare");
                        'g': Report.Run(Report::"RST Bare", false, false);
                        'Q': Log.Add(Report.RunRequestPage(Report::"RST Bare"));
                    end;
                    Log.Add(Step);
                    if Log.Getter() then
                        Log.Flag(Rep.UseRequestPage());
                end;
        end;
    end;

    var
        Log: Codeunit "RST Log";
        Every: TextBuilder;
        Bad: Boolean;
}
