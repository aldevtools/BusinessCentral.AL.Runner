enum 50300 "NOC Enum ABCDEFGHIJ KLMNOPQRSTUVWXYZ"
{
    value(0; A) { }
}

enum 50301 "NOC Caption ABCDEFGHIJ KLMNOPQRSTUVWXYZ"
{
    Caption = 'Declared caption';

    value(0; A) { }
}

// The id order is the reverse of the name order behind the first 30 characters.
enum 50302 "NOC Shared Prefix ABCDEFGHIJ K Two"
{
    value(0; A) { }
}

enum 50303 "NOC Shared Prefix ABCDEFGHIJ K One"
{
    value(0; A) { }
}

enum 50304 "NOC30 ABCDEFGHIJ KLMNOPQRSTUVW"
{
    value(0; A) { }
}

enum 50305 "NOC Short"
{
    Caption = 'Declared short';

    value(0; A) { }
}

enum 50306 "NOC Üml ABCDEFGHIJ KLMNOPQRSTUVWXYZ"
{
    value(0; A) { }
}

enum 50307 "NOC Base"
{
    Extensible = true;

    value(0; A) { }
}

enumextension 50300 "NOC Ext ABCDEFGHIJ KLMNOPQRSTUVWXYZ" extends "NOC Base"
{
    value(1; B) { }
}

permissionset 50300 "NOC Set"
{
    Assignable = true;
}

permissionsetextension 50301 "NOC SetExt ABCDEFGHIJ KLMNOPQRSTUVWXYZ" extends "NOC Set"
{
}

interface "NOC Iface ABCDEFGHIJ KLMNOPQRSTUVWXYZ"
{
    procedure A();
}
