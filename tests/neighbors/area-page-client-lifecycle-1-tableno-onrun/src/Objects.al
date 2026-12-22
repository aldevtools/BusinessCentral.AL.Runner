table 50300 "R Row" { fields { field(1; No; Code[20]) { } }
    procedure Zqxwv(): Text begin exit('Tbl'); end; }
codeunit 50301 "R TableNo" { TableNo = "R Row";
    trigger OnRun() var S: Text; begin S := Zqxwv(); if S <> 'Tbl' then Error('got %1', S); end;
    procedure Zqxwv(): Integer begin exit(5); end; }
codeunit 50310 "R Tests" { Subtype = Test;
    [Test] procedure Other() begin if 1 <> 1 then Error('x'); end;
    [Test] procedure OnRunBare() var R: Record "R Row"; begin Codeunit.Run(Codeunit::"R TableNo", R); end; }
