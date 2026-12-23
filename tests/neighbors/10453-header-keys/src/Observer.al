codeunit 96901 "HK Observer"
{
    SingleInstance = true;

    var
        Seen: Text;
        Wanted: Text;

    procedure Observe(Name: Text; Value: Text)
    begin
        Seen += Name + '=[' + Value + '];';
    end;

    procedure Expect(Name: Text; Value: Text)
    begin
        Wanted += Name + '=[' + Value + '];';
    end;

    procedure Verify()
    var
        Got: Text;
        Want: Text;
    begin
        Got := Seen;
        Want := Wanted;
        Seen := '';
        Wanted := '';
        if Got <> Want then
            Error('seen %1 wanted %2', Got, Want);
    end;
}

table 96900 "HK Blob"
{
    fields
    {
        field(1; Id; Integer) { }
        field(2; Data; Blob) { }
    }
}
