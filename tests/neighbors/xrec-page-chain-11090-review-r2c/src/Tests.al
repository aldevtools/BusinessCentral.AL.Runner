codeunit 52254 "NT11105 Tests"
{
    Subtype = Test;
    TestPermissions = Disabled;

    var
        Log: Codeunit "NT11105 Log";

    local procedure Insert(Mode: Text; Expected: Text)
    var
        Loc: Record Location;
    begin
        Loc.SetFilter(Code, 'XPC*');
        Loc.DeleteAll(false);
        Loc.Reset();
        Log.Start(Mode);
        Loc.Init();
        Loc.Code := 'XPC1';
        Loc.Name := 'CALLER';
        Loc.Insert(true);
        if Log.Dump() <> Expected then
            Error('got %1', Log.Dump());
    end;

    [Test]
    procedure sub_setrange_fields()
    begin
        Insert('sub:setrange:fields', 'x=XPC1/CALLER;');
    end;

    [Test]
    procedure sub_setfilter_fields()
    begin
        Insert('sub:setfilter:fields', 'x=XPC1/CALLER;');
    end;

    [Test]
    procedure sub_setkey_fields()
    begin
        Insert('sub:setkey:fields', 'x=XPC1/CALLER;');
    end;

    [Test]
    procedure sub_reset_fields()
    begin
        Insert('sub:reset:fields', 'x=XPC1/CALLER;');
    end;

    [Test]
    procedure sub_mark_fields()
    begin
        Insert('sub:mark:fields', 'x=XPC1/CALLER;');
    end;

    [Test]
    procedure cu_setrange_fields()
    begin
        Insert('cu:setrange:fields', 'x=XPC1/CALLER;');
    end;

    [Test]
    procedure cu_setfilter_fields()
    begin
        Insert('cu:setfilter:fields', 'x=XPC1/CALLER;');
    end;

    [Test]
    procedure cu_setkey_fields()
    begin
        Insert('cu:setkey:fields', 'x=XPC1/CALLER;');
    end;

    [Test]
    procedure cu_reset_fields()
    begin
        Insert('cu:reset:fields', 'x=XPC1/CALLER;');
    end;

    [Test]
    procedure cu_mark_fields()
    begin
        Insert('cu:mark:fields', 'x=XPC1/CALLER;');
    end;

    [Test]
    procedure sub_setrange_count()
    begin
        Insert('sub:setrange:count', 'n=0;');
    end;

    [Test]
    procedure sub_setfilter_count()
    begin
        Insert('sub:setfilter:count', 'n=0;');
    end;

    [Test]
    procedure cu_setrange_count()
    begin
        Insert('cu:setrange:count', 'n=0;');
    end;

    [Test]
    procedure cu_setfilter_count()
    begin
        Insert('cu:setfilter:count', 'n=0;');
    end;

    [Test]
    procedure none_none_fields()
    begin
        Insert('none:none:fields', 'x=XPC1/CALLER;');
    end;
}
