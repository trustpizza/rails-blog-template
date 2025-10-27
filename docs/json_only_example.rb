# Alternative implementation - JSON only (no redirects)
# Replace the methods in posts_controller.rb with these if you want JSON-only responses:

# PATCH /posts/1/publish
def publish
  if @post.publish!
    render json: { 
      status: 'success', 
      message: 'Post was successfully published.',
      post: { 
        id: @post.id, 
        title: @post.title, 
        published: @post.published,
        published_at: @post.published_at
      } 
    }
  else
    render json: { 
      status: 'error',
      message: 'Failed to publish post.',
      errors: @post.errors.full_messages
    }, status: :unprocessable_entity
  end
end

# PATCH /posts/1/unpublish
def unpublish
  if @post.unpublish!
    render json: { 
      status: 'success',
      message: 'Post was successfully unpublished.',
      post: { 
        id: @post.id, 
        title: @post.title, 
        published: @post.published,
        published_at: @post.published_at
      } 
    }
  else
    render json: { 
      status: 'error',
      message: 'Failed to unpublish post.',
      errors: @post.errors.full_messages
    }, status: :unprocessable_entity
  end
end