pragma solidity ^0.8.22;

import "Lottery.sol";

contract Taxpayer {

 uint age;

 bool isMarried;

 bool iscontract;

 /* Reference to spouse if person is married, address(0) otherwise */
 address spouse;


address  parent1;
address  parent2;

 /* Constant default income tax allowance */
 uint constant  DEFAULT_ALLOWANCE = 5000;

 /* Constant income tax allowance for Older Taxpayers over 65 */
  uint constant ALLOWANCE_OAP = 7000;

 /* Income tax allowance */
 uint tax_allowance;

 uint income;

uint256 rev;


//Parents are taxpayers
 constructor(address p1, address p2) {
   age = 0;
   isMarried = false;
   parent1 = p1;
   parent2 = p2;
   spouse = address(0);
   income = 0;
   tax_allowance = DEFAULT_ALLOWANCE;
   iscontract = true;
 }
 
 function defaultAllowance() public view returns (uint) {
     return age >= 65 ? ALLOWANCE_OAP : DEFAULT_ALLOWANCE;
 }
 
 function _setTaxAllowanceFromSpouse(uint ta) public {
     require(msg.sender == spouse, "only spouse");
     tax_allowance = ta;
 }
 
 function resetTaxAllowance() public returns (uint) {
    require(msg.sender == address(this) || msg.sender == spouse);
		tax_allowance = defaultAllowance();
    return tax_allowance;
 }


 //We require new_spouse != address(0);
 function marry(address new_spouse) public {
		require(
		    new_spouse != parent1 && new_spouse != parent2,
		    "cannot marry parent"
		);
		require(
		    Taxpayer(new_spouse).getParent1() != address(this) &&
		    Taxpayer(new_spouse).getParent2() != address(this),
		    "cannot marry child"
		);
		require(
		    parent1 == address(0) || 
		    (parent1 != Taxpayer(new_spouse).getParent1() &&
		     parent1 != Taxpayer(new_spouse).getParent2()),
		    "cannot marry sibling"
		);
		require(
		    parent2 == address(0) || 
		    (parent2 != Taxpayer(new_spouse).getParent1() &&
		     parent2 != Taxpayer(new_spouse).getParent2()),
		    "cannot marry sibling"
		);
   require(new_spouse != address(0), "invalid spouse");
   require(new_spouse != address(this), "no self marriage");
   require(Taxpayer(new_spouse).isContract(), "spouse must be Taxpayer");
   require(age >= 18, "underage");
   require(Taxpayer(new_spouse).getAge() >= 18, "spouse underage");
   require(spouse == address(0) && !isMarried, "already married");
   require(Taxpayer(new_spouse).getSpouse() == address(0), "spouse already married");

   spouse = new_spouse;
   isMarried = true;

   Taxpayer(new_spouse).setSpouse(address(this));
 }

 function getSpouse() public view returns(address) {
   return spouse;
 }
 
 function getParent1() public view returns(address) {
 	return parent1;
 }
 
 function getParent2() public view returns(address) {
 	return parent2;
 }

 // Helper setter for syncing spouse from counterpart contract
 function setSpouse(address s) public {
   require(Taxpayer(msg.sender).isContract(), "only Taxpayer");
   spouse = s;
   isMarried = (s != address(0));
 }

 // Public getters to support validation
 function getAge() public view returns(uint) {
   return age;
 }

 function getIsMarried() public view returns(bool) {
   return isMarried;
 }

 function divorce() public {
   address other = spouse;
   spouse = address(0);
   isMarried = false;
   resetTaxAllowance();
   // enforce symmetric divorce if the other is a Taxpayer contract
   if (other != address(0) && Taxpayer(other).isContract()) {
     Taxpayer(other).setSpouse(address(0));
     Taxpayer(other).resetTaxAllowance();
   }
 }

 function transferAllowance(uint change) public {
     require(isMarried && spouse != address(0), "not married");
     require(change <= tax_allowance, "insufficient allowance");
 
     tax_allowance -= change;
     Taxpayer(spouse)._setTaxAllowanceFromSpouse(
         Taxpayer(spouse).getTaxAllowance() + change
     );
 }


 function haveBirthday() public {
  age++;
  if (age == 65){
 		tax_allowance += 2000;
  }
 }

 function setTaxAllowance(uint ta) public {
    bool fromTaxpayer = Taxpayer(msg.sender).isContract();
    bool fromLottery = Lottery(msg.sender).isContract();
    require(fromTaxpayer || fromLottery, "unauthorized");
    require(!isMarried, "cannot set allowance while married");
 
     tax_allowance = ta;
 }

  function getTaxAllowance() public view returns(uint) {
    return tax_allowance;
  }
  function getTaxableIncome() public view returns(uint) {
	  uint inc = income;
	  uint allow = tax_allowance;
	  return inc > allow ? inc - allow : 0;
  }
  function isContract() public view returns(bool){
    return iscontract;
  }
  

  function joinLottery(address lot, uint256 r) public {
    Lottery l = Lottery(lot);
    l.commit(keccak256(abi.encode(r)));
    rev = r;
  }
   function revealLottery(address lot, uint256 r) public {
    Lottery l = Lottery(lot);
    l.reveal(r);
    rev = 0;
  }

}
