//SPDX-License-Identifier: MIT
/*
 _                        _      _         __                _  _  _____ 
| |__   _   _  _ __ ___  | |__  | |  ___  / _|  ___    ___  | |/ ||___ / 
| '_ \ | | | || '_ ` _ \ | '_ \ | | / _ \| |_  / _ \  / _ \ | || |  |_ \ 
| | | || |_| || | | | | || |_) || ||  __/|  _|| (_) || (_) || || | ___) |
|_| |_| \__,_||_| |_| |_||_.__/ |_| \___||_|   \___/  \___/ |_||_||____/ 
                                                                         
https://t.me/humblefool13    
                                                                  
*/

pragma solidity ^0.8.30;

import {IERC20} from "@openzeppelin/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/token/ERC20/utils/SafeERC20.sol";
import {Ownable} from "@openzeppelin/access/Ownable.sol";
import {ReentrancyGuard} from "@openzeppelin/utils/ReentrancyGuard.sol";

/**
 * @title ShopReceiver
 * @notice A contract for receiving payments in multiple ERC20 currencies for shop purchases
 * @dev This contract allows customers to make purchases using supported ERC20 tokens.
 *      The contract owner can manage supported currencies and the payout address.
 *      All purchases are protected against reentrancy attacks.
 */
contract ShopReceiver is Ownable, ReentrancyGuard {
    using SafeERC20 for IERC20;

    /**
     * @notice Mapping of currency addresses to their IERC20 interface instances
     * @dev Only currencies added by the owner can be used for purchases
     */
    mapping(address => IERC20) public currencies;

    /**
     * @notice The address where all payments are sent
     * @dev This address receives all funds from purchases
     */
    address public payoutAddress;

    /**
     * @notice The total number of orders processed
     * @dev Increments with each successful purchase
     */
    uint32 public orderCount = 0;

    /**
     * @notice The number of decimals used for amount calculations
     * @dev Used to convert human-readable amounts to token units
     */
    uint8 public constant decimals = 6;

    /**
     * @notice Error thrown when attempting to use an unsupported currency
     * @dev Emitted when a purchase is attempted with a currency not in the currencies mapping
     */
    error UnSupportedCurrency();

    /**
     * @notice Error thrown when an invalid payout address is provided
     * @dev Emitted when attempting to set the payout address to the zero address
     */
    error InvalidPayoutAddress();

    /**
     * @notice Event emitted when a purchase is completed
     * @param user The address of the customer making the purchase
     * @param amount The purchase amount (in human-readable units, before decimal conversion)
     * @param currency The address of the ERC20 token used for payment
     * @param orderId The unique identifier for this order
     */
    event Purchase(
        address indexed user,
        uint64 amount,
        address indexed currency,
        uint32 indexed orderId
    );

    /**
     * @notice Initializes the ShopReceiver contract
     * @dev Sets the initial payout address and contract owner
     * @param _payoutAddress The address where all payments will be sent
     * @custom:error InvalidPayoutAddress Thrown if _payoutAddress is the zero address
     */
    constructor(address _payoutAddress) Ownable(msg.sender) {
        if (_payoutAddress == address(0)) revert InvalidPayoutAddress();
        payoutAddress = _payoutAddress;
    }

    /**
     * @notice Updates the payout address where all payments are sent
     * @dev Only callable by the contract owner
     * @param _payoutAddress The new address to receive payments
     * @custom:error InvalidPayoutAddress Thrown if _payoutAddress is the zero address
     */
    function setPayoutAddress(address _payoutAddress) external onlyOwner {
        if (_payoutAddress == address(0)) revert InvalidPayoutAddress();
        payoutAddress = _payoutAddress;
    }

    /**
     * @notice Adds a new currency to the list of supported payment tokens
     * @dev Only callable by the contract owner. Overwrites existing currency if already set.
     * @param _currency The address of the ERC20 token to add as a supported currency
     */
    function setCurrency(address _currency) external onlyOwner {
        currencies[_currency] = IERC20(_currency);
    }

    /**
     * @notice Removes a currency from the list of supported payment tokens
     * @dev Only callable by the contract owner. Removes the currency from the mapping.
     * @param _currency The address of the ERC20 token to remove from supported currencies
     */
    function removeCurrency(address _currency) external onlyOwner {
        delete currencies[_currency];
    }

    /**
     * @notice Processes a purchase payment from a customer
     * @dev Transfers the specified amount of the specified currency from the caller to the payout address.
     *      The amount is multiplied by 10^decimals to convert to token units.
     *      Protected against reentrancy attacks.
     * @param _amount The purchase amount in human-readable units (will be multiplied by 10^decimals)
     * @param _currency The address of the ERC20 token to use for payment
     * @custom:error UnSupportedCurrency Thrown if _currency is not in the supported currencies mapping
     */
    function purchase(uint64 _amount, address _currency) external nonReentrant {
        IERC20 currency = currencies[_currency];
        if (address(currency) == address(0)) revert UnSupportedCurrency();
        currency.safeTransferFrom(
            msg.sender,
            payoutAddress,
            _amount * 10 ** decimals
        );
        orderCount++;
        emit Purchase(msg.sender, _amount, _currency, orderCount);
    }
}
