# Nested Category System Documentation

## Overview

Your blog now supports **nestable categories** with unlimited depth and a robust tagging system. This allows you to organize content hierarchically while maintaining cross-cutting concerns through tags.

## Features Implemented

### ✅ Nested Categories
- Categories can have parent categories and subcategories
- Unlimited nesting depth
- Self-referential validation prevents circular references
- Efficient subtree queries using recursive CTEs

### ✅ Flexible Post Organization
- Posts can belong to any category (including subcategories)
- Posts can optionally have no category
- Rich tagging system for cross-category organization

### ✅ Role-Based Access
- **Authors**: Create and edit their own posts
- **Publishers**: Publish/unpublish any post
- **Admins**: Full access to everything

## Category Structure Example

```
Sports
├── Football
│   ├── NFL
│   └── College Football
└── Basketball

Technology
└── Programming
    ├── Ruby
    └── JavaScript
```

## Key Methods

### Category Model

```ruby
# Get all posts in this category and all subcategories
sports = Category.find_by(name: 'Sports')
all_sports_posts = sports.all_posts

# Get breadcrumb trail
nfl = Category.find_by(name: 'NFL')
breadcrumbs = nfl.breadcrumbs # => [Sports, Football, NFL]

# Check hierarchy relationships
nfl.root? # => false
sports.leaf? # => false (has children)
nfl.depth # => 2

# Get immediate children
sports.children # => [Football, Basketball]

# Navigate up the tree
nfl.parent # => Football category
```

### Post Model

```ruby
# Find posts by category tree
Post.in_category_tree(sports_category)

# Find posts by tag
Post.with_tag('tutorial')

# Get category breadcrumbs for a post
post.category_breadcrumbs # => [Sports, Football, NFL]

# Check if post is in a category tree
post.in_category_tree?(sports_category) # => true if in Sports or any subcategory
```

## Usage Examples

### Creating Nested Categories

```ruby
# Create parent category
sports = Category.create!(name: 'Sports', slug: 'sports')

# Create child category
football = Category.create!(name: 'Football', slug: 'football', parent: sports)

# Create grandchild category
nfl = Category.create!(name: 'NFL', slug: 'nfl', parent: football)
```

### Creating Posts with Categories and Tags

```ruby
# Create a post in a nested category
post = Post.create!(
  title: 'Super Bowl Recap',
  author: author_user,
  category: nfl,  # This is a subcategory
  published: true,
  published_at: Time.current
)

# Add tags for cross-cutting organization
post.tags << Tag.find_or_create_by(name: 'sports')
post.tags << Tag.find_or_create_by(name: 'news')
post.tags << Tag.find_or_create_by(name: 'recap')
```

### Querying Content

```ruby
# Get all sports content (including from subcategories)
sports = Category.find_by(name: 'Sports')
all_sports_posts = sports.all_posts

# Get only NFL posts
nfl_posts = Category.find_by(name: 'NFL').posts

# Get all tutorial posts regardless of category
tutorial_posts = Post.with_tag('tutorial')

# Get published sports tutorials
published_sports_tutorials = Post.published
                                 .joins(:category, :tags)
                                 .where(categories: { id: sports.subtree_ids })
                                 .where(tags: { name: 'tutorial' })
```

## Validation & Safety

- **Circular Reference Prevention**: Categories cannot be their own parent or ancestor
- **Unique Names**: Category names must be unique within the same parent scope
- **Cascade Deletion**: Deleting a category moves child categories up one level
- **Post Safety**: Deleting a category sets posts' category_id to null

## Database Schema

### Categories Table
- `id`: Primary key
- `name`: Category name (required, unique per parent)
- `slug`: URL-friendly slug
- `parent_id`: Self-reference to parent category (nullable)
- `created_at`, `updated_at`: Timestamps

### Posts Table
- `category_id`: Foreign key to categories (nullable)
- All existing fields preserved

### Tags & Taggings
- Unchanged from original implementation
- Many-to-many relationship via join table

## Best Practices

1. **Use Categories for Hierarchical Organization**: Structure content by topic area
2. **Use Tags for Cross-Cutting Concerns**: Mark content by type, difficulty, etc.
3. **Keep Category Trees Reasonable**: Avoid going more than 4-5 levels deep
4. **Consistent Naming**: Use clear, descriptive category names
5. **Breadcrumb Navigation**: Use `category.breadcrumbs` for user navigation

This system gives you the flexibility to organize content both hierarchically (via nested categories) and horizontally (via tags), making it easy to find related content regardless of how it's categorized.