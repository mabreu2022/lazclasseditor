{ This file was automatically created by Lazarus. Do not edit!
  This source is only used to compile and install the package.
 }

unit lazclassarchitect;

{$warn 5023 off : no warning about unused units}
interface

uses
  lazclassarchitect_register, uLazClassArchitect.Contracts, 
  uLazClassArchitect.Models, uLazClassArchitect.TypeMapper, 
  uLazClassArchitect.FirebirdReader, uLazClassArchitect.PascalGen, 
  uLazClassArchitect.CodeInspector, uLazClassArchitect.IDEInjector, 
  ufrmLazClassArchitect, LazarusPackageIntf;

implementation

procedure Register;
begin
  RegisterUnit('lazclassarchitect_register', 
    @lazclassarchitect_register.Register);
end;

initialization
  RegisterPackage('lazclassarchitect', @Register);
end.
