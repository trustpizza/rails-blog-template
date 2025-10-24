# Blog API Documentation

## Overview

This Rails blog application provides both a web interface and a comprehensive RESTful API. The API is versioned and follows RESTful conventions with JSON responses.

## Base URL

```
https://yourdomain.com/api/v1
```

## Authentication

The API uses Bearer token authentication. Include your API token in the Authorization header:

```
Authorization: Bearer YOUR_API_TOKEN
```

### Getting an API Token

API tokens are automatically generated when users are created. To get your token:

1. Sign up/login through the web interface or API
2. Access your User record - the `api_token` field contains your token
3. Use this token for all authenticated API requests

### Regenerating Tokens

```ruby
# In Rails console or through API endpoint (to be implemented)
user.regenerate_api_token!
```

## Response Format

All API responses follow this consistent format:

### Success Response
```json
{
  "data": { ... },           // Single resource
  "items": [ ... ],          // Multiple resources  
  "meta": {                  // Pagination/metadata
    "current_page": 1,
    "per_page": 20,
    "total_count": 100,
    "total_pages": 5
  },
  "message": "Success message" // Optional
}
```

### Error Response
```json
{
  "error": {
    "type": "ValidationError",
    "message": "Resource could not be created",
    "details": ["Field is required", "Another validation error"]
  }
}
```

## Authentication Requirements

- **Public endpoints**: No authentication required
- **User endpoints**: Requires valid API token
- **Admin endpoints**: Requires admin role + valid API token

## API Endpoints

### Posts API

#### GET /api/v1/posts
Get list of published posts

**Authentication**: None required  
**Parameters**:
- `page` (integer, optional): Page number (default: 1)
- `per_page` (integer, optional): Items per page (default: 20, max: 100)
- `category_id` (integer, optional): Filter by category
- `tag` (string, optional): Filter by tag name
- `author_id` (integer, optional): Filter by author
- `search` (string, optional): Search in title and content

**Response**:
```json
{
  "posts": [
    {
      "id": 1,
      "title": "My Blog Post",
      "slug": "my-blog-post",
      "content": "Full post content...",
      "excerpt": "Brief excerpt...",
      "published": true,
      "published_at": "2024-01-15T10:30:00Z",
      "author": {
        "id": 1,
        "email": "author@example.com"
      },
      "category": {
        "id": 1,
        "name": "Technology",
        "breadcrumbs": ["Technology"]
      },
      "tags": [
        {"id": 1, "name": "Rails", "slug": "rails"},
        {"id": 2, "name": "API", "slug": "api"}
      ],
      "created_at": "2024-01-15T10:00:00Z",
      "updated_at": "2024-01-15T10:30:00Z"
    }
  ],
  "meta": {
    "current_page": 1,
    "per_page": 20,
    "total_count": 1,
    "total_pages": 1
  }
}
```

#### GET /api/v1/posts/drafts
Get user's draft posts

**Authentication**: Required  
**Parameters**: Same as above

#### GET /api/v1/posts/search
Search posts

**Authentication**: None required  
**Parameters**:
- `q` (string, required): Search query

#### GET /api/v1/posts/:id
Get single post

**Authentication**: None required (for published posts)

#### POST /api/v1/posts
Create new post

**Authentication**: Required (Author, Publisher, or Admin)  
**Request Body**:
```json
{
  "post": {
    "title": "New Post Title",
    "content": "Post content...",
    "category_id": 1,
    "tag_names": ["Rails", "API", "New Tag"]
  }
}
```

#### PATCH /api/v1/posts/:id
Update post

**Authentication**: Required (own posts or admin)

#### DELETE /api/v1/posts/:id
Delete post

**Authentication**: Required (own posts or admin)

#### PATCH /api/v1/posts/:id/publish
Publish a post

**Authentication**: Required (Publisher or Admin)

#### PATCH /api/v1/posts/:id/unpublish
Unpublish a post

**Authentication**: Required (Publisher or Admin)

### Categories API

#### GET /api/v1/categories
Get all categories

**Authentication**: None required

**Response**:
```json
{
  "categories": [
    {
      "id": 1,
      "name": "Technology",
      "slug": "technology",
      "parent_id": null,
      "breadcrumbs": ["Technology"],
      "depth": 0,
      "is_leaf": false,
      "children_count": 2,
      "posts_count": 5,
      "created_at": "2024-01-15T10:00:00Z",
      "updated_at": "2024-01-15T10:00:00Z"
    }
  ]
}
```

#### GET /api/v1/categories/tree
Get category hierarchy as tree

**Authentication**: None required

**Response**:
```json
{
  "categories": [
    {
      "id": 1,
      "name": "Technology",
      "slug": "technology",
      "posts_count": 5,
      "children": [
        {
          "id": 2,
          "name": "Web Development",
          "slug": "web-development",
          "posts_count": 3,
          "children": []
        }
      ]
    }
  ]
}
```

#### GET /api/v1/categories/:id
Get single category with recent posts

**Authentication**: None required

#### GET /api/v1/categories/:id/posts
Get posts in category

**Authentication**: None required

#### POST /api/v1/categories
Create category

**Authentication**: Required (Admin only)  
**Request Body**:
```json
{
  "category": {
    "name": "New Category",
    "parent_id": 1
  }
}
```

#### PATCH /api/v1/categories/:id
Update category

**Authentication**: Required (Admin only)

#### DELETE /api/v1/categories/:id
Delete category

**Authentication**: Required (Admin only)  
**Note**: Cannot delete categories with posts

### Tags API

#### GET /api/v1/tags
Get all tags with usage counts

**Authentication**: None required  
**Parameters**:
- `page`, `per_page`: Pagination
- `search` (string, optional): Filter by name
- `taggable_type` (string, optional): Filter by what they tag (e.g., "Post")

**Response**:
```json
{
  "tags": [
    {
      "id": 1,
      "name": "Rails",
      "slug": "rails",
      "usage_count": 15,
      "posts_count": 12,
      "created_at": "2024-01-15T10:00:00Z",
      "updated_at": "2024-01-15T10:00:00Z"
    }
  ],
  "meta": {
    "current_page": 1,
    "per_page": 20,
    "total_count": 1,
    "total_pages": 1
  }
}
```

#### GET /api/v1/tags/popular
Get most popular tags

**Authentication**: None required  
**Parameters**:
- `limit` (integer, optional): Number of tags to return (default: 10)

#### GET /api/v1/tags/search
Search tags for autocomplete

**Authentication**: None required  
**Parameters**:
- `q` (string, required): Search query

**Response**:
```json
{
  "tags": [
    {"id": 1, "name": "Rails", "slug": "rails"},
    {"id": 2, "name": "Ruby", "slug": "ruby"}
  ],
  "query": "ru"
}
```

#### GET /api/v1/tags/:id
Get single tag with recent posts

**Authentication**: None required

#### GET /api/v1/tags/:id/posts
Get posts tagged with this tag

**Authentication**: None required

#### POST /api/v1/tags
Create single tag

**Authentication**: Required (Admin only)

#### POST /api/v1/tags/bulk_create
Create multiple tags at once

**Authentication**: Required (Admin only)  
**Request Body**:
```json
{
  "tag_names": ["New Tag 1", "New Tag 2", "Existing Tag"]
}
```

**Response**:
```json
{
  "created": [
    {"id": 10, "name": "New Tag 1", "slug": "new-tag-1"},
    {"id": 11, "name": "New Tag 2", "slug": "new-tag-2"}
  ],
  "existing": [
    {"id": 5, "name": "Existing Tag", "slug": "existing-tag"}
  ],
  "errors": [],
  "message": "Created 2 tags, found 1 existing"
}
```

#### PATCH /api/v1/tags/:id
Update tag

**Authentication**: Required (Admin only)

#### DELETE /api/v1/tags/:id
Delete tag

**Authentication**: Required (Admin only)  
**Note**: Cannot delete tags that are in use

## Role-Based Access Control

### User Roles
- **Author**: Can create and edit own posts
- **Publisher**: Can publish/unpublish any posts + Author permissions  
- **Admin**: Full access to all resources

### Permission Matrix

| Action | Author | Publisher | Admin |
|--------|--------|-----------|-------|
| View published posts | ✅ | ✅ | ✅ |
| Create posts | ✅ | ✅ | ✅ |
| Edit own posts | ✅ | ✅ | ✅ |
| Edit any posts | ❌ | ❌ | ✅ |
| Publish posts | ❌ | ✅ | ✅ |
| Manage categories | ❌ | ❌ | ✅ |
| Manage tags | ❌ | ❌ | ✅ |

## Error Codes

- `200` - Success
- `201` - Created
- `400` - Bad Request
- `401` - Unauthorized (invalid/missing token)
- `403` - Forbidden (insufficient permissions)
- `404` - Not Found
- `422` - Unprocessable Entity (validation errors)
- `500` - Internal Server Error

## Example API Usage

### Get all posts with category filtering
```bash
curl -H "Content-Type: application/json" \
     "https://yourdomain.com/api/v1/posts?category_id=1&page=1&per_page=10"
```

### Create a new post
```bash
curl -X POST \
     -H "Content-Type: application/json" \
     -H "Authorization: Bearer YOUR_TOKEN" \
     -d '{
       "post": {
         "title": "My New Post",
         "content": "This is the content...",
         "category_id": 1,
         "tag_names": ["Rails", "API"]
       }
     }' \
     "https://yourdomain.com/api/v1/posts"
```

### Search posts
```bash
curl -H "Content-Type: application/json" \
     "https://yourdomain.com/api/v1/posts/search?q=rails+tutorial"
```

### Get category tree
```bash
curl -H "Content-Type: application/json" \
     "https://yourdomain.com/api/v1/categories/tree"
```

### Get popular tags
```bash
curl -H "Content-Type: application/json" \
     "https://yourdomain.com/api/v1/tags/popular?limit=5"
```

## Rate Limiting

Currently no rate limiting is implemented. Consider adding rate limiting for production use.

## CORS

CORS is configured to allow requests from any origin in development. Configure appropriately for production.

## Frontend Testing

The application maintains a barebones frontend at the root URL for easy testing of the API functionality through a web interface.