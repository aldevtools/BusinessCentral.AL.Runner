table 50100 "NB Plain"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Descr; Text[30]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }
}

table 50101 "NB Coded"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Descr; Text[30]) { }
    }
    keys
    {
        key(PK; Id) { Clustered = true; }
    }

    trigger OnModify()
    var
        Ctl: Codeunit "NB Ctl";
    begin
        Ctl.Add('tableModify');
        if Ctl.Get('tableError') then
            Error('table refuses');
    end;
}

codeunit 50102 "NB Ctl"
{
    SingleInstance = true;

    var
        Log: Text;
        Flags: List of [Text];

    procedure Reset(Flag: Text)
    begin
        Log := '';
        Clear(Flags);
        Flags.Add(Flag);
    end;

    procedure Get(Flag: Text): Boolean
    begin
        exit(Flags.Contains(Flag));
    end;

    procedure Add(Entry: Text)
    begin
        Log += Entry + ';';
    end;

    procedure Trace(): Text
    begin
        exit(Log);
    end;
}
