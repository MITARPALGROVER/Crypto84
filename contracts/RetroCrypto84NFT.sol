// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title RetroCrypto84NFT
 * @dev NFT contract for CRYPTO'84 retro-themed NFTs
 */
contract RetroCrypto84NFT is ERC721URIStorage, Ownable {
    uint256 private _nextTokenId;

    // Mapping from token ID to price in wei
    mapping(uint256 => uint256) public tokenPrices;
    
    // Mapping from token ID to sale status
    mapping(uint256 => bool) public isForSale;
    
    // Events
    event NFTMinted(uint256 indexed tokenId, address indexed owner, string tokenURI, uint256 price);
    event NFTListed(uint256 indexed tokenId, uint256 price);
    event NFTSold(uint256 indexed tokenId, address indexed from, address indexed to, uint256 price);
    event NFTDelisted(uint256 indexed tokenId);

    constructor() ERC721("RetroCrypto84", "RC84") Ownable(msg.sender) {
        _nextTokenId = 1;
    }

    /**
     * @dev Mint a new NFT
     * @param tokenURI The metadata URI for the NFT
     * @param price The initial price for the NFT (in wei)
     */
    function mintNFT(string memory tokenURI, uint256 price) public returns (uint256) {
        uint256 tokenId = _nextTokenId++;

        _safeMint(msg.sender, tokenId);
        _setTokenURI(tokenId, tokenURI);
        
        if (price > 0) {
            tokenPrices[tokenId] = price;
            isForSale[tokenId] = true;
        }

        emit NFTMinted(tokenId, msg.sender, tokenURI, price);
        return tokenId;
    }

    /**
     * @dev List NFT for sale
     * @param tokenId The ID of the token to list
     * @param price The price in wei
     */
    function listNFT(uint256 tokenId, uint256 price) public {
        require(ownerOf(tokenId) == msg.sender, "You don't own this NFT");
        require(price > 0, "Price must be greater than 0");
        
        tokenPrices[tokenId] = price;
        isForSale[tokenId] = true;
        
        emit NFTListed(tokenId, price);
    }

    /**
     * @dev Delist NFT from sale
     * @param tokenId The ID of the token to delist
     */
    function delistNFT(uint256 tokenId) public {
        require(ownerOf(tokenId) == msg.sender, "You don't own this NFT");
        
        isForSale[tokenId] = false;
        
        emit NFTDelisted(tokenId);
    }

    /**
     * @dev Buy an NFT
     * @param tokenId The ID of the token to buy
     */
    function buyNFT(uint256 tokenId) public payable {
        require(isForSale[tokenId], "NFT is not for sale");
        require(msg.value >= tokenPrices[tokenId], "Insufficient payment");
        
        address seller = ownerOf(tokenId);
        require(seller != msg.sender, "You already own this NFT");
        
        uint256 price = tokenPrices[tokenId];
        
        // Transfer NFT to buyer
        _transfer(seller, msg.sender, tokenId);
        
        // Mark as not for sale
        isForSale[tokenId] = false;
        
        // Transfer payment to seller
        payable(seller).transfer(price);
        
        // Refund excess payment
        if (msg.value > price) {
            payable(msg.sender).transfer(msg.value - price);
        }
        
        emit NFTSold(tokenId, seller, msg.sender, price);
    }

    /**
     * @dev Get all NFTs owned by an address
     * @param owner The address to query
     */
    function getNFTsByOwner(address owner) public view returns (uint256[] memory) {
        uint256 totalSupply = _nextTokenId - 1;
        uint256 balance = balanceOf(owner);
        uint256[] memory ownedTokens = new uint256[](balance);
        
        uint256 counter = 0;
        for (uint256 i = 1; i <= totalSupply; i++) {
            if (_ownerOf(i) == owner) {
                ownedTokens[counter] = i;
                counter++;
            }
        }
        
        return ownedTokens;
    }

    /**
     * @dev Get all NFTs that are for sale
     */
    function getNFTsForSale() public view returns (uint256[] memory) {
        uint256 totalSupply = _nextTokenId - 1;
        
        // First count how many are for sale
        uint256 forSaleCount = 0;
        for (uint256 i = 1; i <= totalSupply; i++) {
            if (_ownerOf(i) != address(0) && isForSale[i]) {
                forSaleCount++;
            }
        }
        
        // Create array and populate it
        uint256[] memory forSaleTokens = new uint256[](forSaleCount);
        uint256 counter = 0;
        for (uint256 i = 1; i <= totalSupply; i++) {
            if (_ownerOf(i) != address(0) && isForSale[i]) {
                forSaleTokens[counter] = i;
                counter++;
            }
        }
        
        return forSaleTokens;
    }

    /**
     * @dev Get total number of minted NFTs
     */
    function getTotalSupply() public view returns (uint256) {
        return _nextTokenId - 1;
    }
}
